local _, ns = ...
local L = ns.L
local CrossGambling = ns.CG

local uiThemes = {
    "Classic",
    "Slick"
}

function CrossGambling:AttachWagerCurrency(input, parent, rightAnchor, styleButton)
    if not self:IsForeverClient() then return end

    local choices = {
        { value = "g", text = L["Currency_Gold"] },
        { value = "s", text = L["Currency_Silver"] },
        { value = "c", text = L["Currency_Copper"] },
    }
    local currencyButton = CreateFrame("Button", nil, parent, styleButton and "BackdropTemplate" or "UIPanelButtonTemplate")
    currencyButton:SetSize(80, 18)
    currencyButton:SetPoint("TOPRIGHT", rightAnchor, "BOTTOMRIGHT", 0, -4)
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

    local picker = CreateFrame("Frame", "CrossGamblingThemePicker", UIParent, "BasicFrameTemplateWithInset")
    picker:SetSize(1000, 320)
    picker:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    picker:SetMovable(true)
    picker:EnableMouse(true)
    picker:SetUserPlaced(true)
    picker:SetClampedToScreen(true)
    picker:RegisterForDrag("LeftButton")
    picker:SetScript("OnDragStart", picker.StartMoving)
    picker:SetScript("OnDragStop", picker.StopMovingOrSizing)
    self.themePickerFrame = picker

    local header = picker:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    header:SetPoint("TOP", picker, "TOP", 0, -2)
    header:SetText("CrossGambling")

    local subtext = picker:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    subtext:SetPoint("TOP", picker, "TOP", 0, -50)
    subtext:SetText(L["Theme_ChooseBetweenClassicOrSlickStyleClick"])

    local pickerSelected = "Slick"

    local classicThumb = picker:CreateTexture(nil, "ARTWORK")
    classicThumb:SetPoint("BOTTOMLEFT", picker, "BOTTOMLEFT", 0, 10)
    classicThumb:SetTexture("Interface\\AddOns\\CrossGambling\\media\\ClassicTheme.tga")

    local slickThumb = picker:CreateTexture(nil, "ARTWORK")
    slickThumb:SetPoint("BOTTOMRIGHT", picker, "BOTTOMRIGHT", 0, 10)
    slickThumb:SetTexture("Interface\\AddOns\\CrossGambling\\media\\NewTheme.tga")
    slickThumb:SetSize(608, 280)

    local function makeRadioBtn(parent, label, x, y)
        local btn = CreateFrame("CheckButton", nil, parent)
        btn:SetSize(26, 26)
        btn:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", x, y)
        btn:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
        btn:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
        btn:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight")
        btn:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
        local lbl = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        lbl:SetPoint("LEFT", btn, "RIGHT", 4, 0)
        lbl:SetText(label)
        return btn
    end

    local oldThemeBtn = makeRadioBtn(picker, L["Theme_OldTheme"], 220, 10)
    local newThemeBtn = makeRadioBtn(picker, L["Theme_NewTheme"], 620, 10)
    newThemeBtn:SetChecked(true)

    oldThemeBtn:SetScript("OnClick", function()
        pickerSelected = "Classic"
        oldThemeBtn:SetChecked(true)
        newThemeBtn:SetChecked(false)
    end)

    newThemeBtn:SetScript("OnClick", function()
        pickerSelected = "Slick"
        newThemeBtn:SetChecked(true)
        oldThemeBtn:SetChecked(false)
    end)

    local function confirmChoice(theme)
        self.db.global.themechoice = 0
        self.db.global.theme = theme
        picker:Hide()
        self.uiBuilt = true
        CGTheme:ClearRegistry()
        if theme == uiThemes[2] then
            self:DrawMainEvents()
        else
            self:DrawMainEvents2()
        end
    end

    local confirmBtn = CreateFrame("Button", nil, picker, "UIPanelButtonTemplate")
    confirmBtn:SetSize(100, 26)
    confirmBtn:SetPoint("BOTTOM", picker, "BOTTOM", 0, 10)
    confirmBtn:SetText(L["Theme_Confirm"])
    confirmBtn:SetScript("OnClick", function()
        confirmChoice(pickerSelected)
    end)

    picker.CloseButton:SetScript("OnClick", function()
        confirmChoice("Slick")
    end)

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

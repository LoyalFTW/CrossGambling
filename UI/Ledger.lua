local _, ns = ...
local L = ns.L
local CrossGambling = ns.CG

local filterLabels = {
    Paid = L["Ledger_FilterPaid"],
    Outstanding = L["Ledger_FilterOutstanding"],
    All = L["Ledger_FilterAll"],
}

local ledgerFrames, ledgerButtons, ledgerFonts, ledgerInputs, ledgerPanels = {}, {}, {}, {}, {}
local LEDGER_BACKDROP = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
}

local function ledgerName(name)
    return "|cffffffff" .. name .. "|r"
end

local function selectedLedgerPlayer(frame, addon)
    local entry = addon:GetLedgerEntry(frame.selectedId)
    return entry and entry.loser or frame.historyPlayer or frame.playerFilter
end

local function styleDebtRow(row, selected, color, index)
    if selected then
        row.background:SetColorTexture(math.min(1, color.r + 0.08), math.min(1, color.g + 0.08), math.min(1, color.b + 0.08), 0.95)
    else
        row.background:SetColorTexture(color.r, color.g, color.b, index % 2 == 0 and 0.55 or 0.2)
    end
    row.selectionBorder:SetShown(selected)
end

local function register(theme, object, registry, method)
    if object._ledgerRegistry ~= theme[registry] then
        theme[method](theme, object)
        object._ledgerRegistry = theme[registry]
    end
end

local function chrome(control, slick)
    if not control._ledgerTextures then
        control._ledgerTextures = {}
        for _, region in ipairs({ control:GetRegions() }) do
            if region:GetObjectType() == "Texture" then
                table.insert(control._ledgerTextures, { region, region:IsShown() })
            end
        end
    end
    for _, texture in ipairs(control._ledgerTextures) do
        texture[1]:SetShown(not slick and texture[2])
    end
    if control.NineSlice then control.NineSlice:SetShown(not slick) end
    if control.Inset then control.Inset:SetShown(not slick) end
end

function CrossGambling:RestylePaymentLedger()
    local theme = CGTheme
    local slick = theme and theme:GetTheme() == "Slick"
    for _, frame in ipairs(ledgerFrames) do
        chrome(frame, slick)
        frame:SetBackdrop(slick and LEDGER_BACKDROP or nil)
        if slick then
            frame:SetBackdropBorderColor(0, 0, 0)
            frame:SetBackdropColor(theme._frameColor.r, theme._frameColor.g, theme._frameColor.b)
            register(theme, frame, "_frameFrames", "RegisterFrame")
        end
        if frame.TitleText then
            frame.TitleText:ClearAllPoints()
            frame.TitleText:SetPoint("TOPLEFT", frame, "TOPLEFT", slick and 16 or 32, slick and -11 or -5)
            frame.TitleText:SetPoint("RIGHT", frame, "RIGHT", -40, 0)
            frame.TitleText:SetJustifyH(slick and "LEFT" or "CENTER")
        end
    end
    for _, control in ipairs(ledgerButtons) do
        chrome(control, slick)
        if not control._ledgerSlickHighlight then
            control._ledgerClassicHighlight = control:GetHighlightTexture()
            local highlight = control:CreateTexture(nil, "HIGHLIGHT")
            highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
            highlight:SetBlendMode("ADD")
            highlight:SetAllPoints()
            control._ledgerSlickHighlight = highlight
        end
        control._ledgerSlickHighlight:SetShown(slick)
        control:SetHighlightTexture(slick and control._ledgerSlickHighlight or control._ledgerClassicHighlight)
        control:SetBackdrop(slick and LEDGER_BACKDROP or nil)
        if slick then
            control:SetBackdropBorderColor(0, 0, 0)
            control:SetBackdropColor(theme._buttonColor.r, theme._buttonColor.g, theme._buttonColor.b)
            register(theme, control, "_btnFrames", "RegisterBtn")
            control:GetFontString():SetFont(theme:GetFontPath(), math.min(14, theme:GetFontSize()), theme:GetFontFlags())
        else
            control:GetFontString():SetFontObject("GameFontNormal")
        end
        if control._ledgerFilter then
            local selected = self.paymentLedgerFrame and self.paymentLedgerFrame.filter == control._ledgerFilter
            control._ledgerFilterBorder:SetShown(selected)
            control:SetText((selected and "|cffffffff" or "|cffbbbbbb") .. filterLabels[control._ledgerFilter] .. "|r")
            if slick and selected then
                control:SetBackdropColor(math.min(1, theme._buttonColor.r + 0.08), math.min(1, theme._buttonColor.g + 0.08), math.min(1, theme._buttonColor.b + 0.08), 0.95)
            end
        end
    end
    for _, input in ipairs(ledgerInputs) do
        chrome(input, slick)
        input:SetBackdrop(slick and LEDGER_BACKDROP or nil)
        if slick then
            input:SetBackdropBorderColor(0, 0, 0)
            input:SetBackdropColor(theme._sideColor.r, theme._sideColor.g, theme._sideColor.b)
            input:SetFont(theme:GetFontPath(), math.min(12, theme:GetFontSize()), theme:GetFontFlags())
            register(theme, input, "_sideFrames", "RegisterSide")
        else
            input:SetFontObject("ChatFontNormal")
        end
    end
    for _, field in ipairs(ledgerFonts) do
        if slick then
            register(theme, field, "_fontStrings", "RegisterFont")
            field:SetFont(theme:GetFontPath(), math.min(field._ledgerTitle and 14 or 12, theme:GetFontSize()), theme:GetFontFlags())
            field:SetTextColor(theme:GetFontColor())
        else
            field:SetFontObject(_G[field._ledgerFontObject or "GameFontHighlightSmall"])
        end
    end
    for _, panel in ipairs(ledgerPanels) do
        local color = slick and theme._sideColor or { r = 0.12, g = 0.12, b = 0.12 }
        panel:SetBackdropColor(color.r, color.g, color.b)
        if slick then register(theme, panel, "_sideFrames", "RegisterSide") end
    end
    local ledger = self.paymentLedgerFrame
    if ledger then
        local color = theme and theme._sideColor or { r = 0.2, g = 0.2, b = 0.2 }
        for index, row in ipairs(ledger.rows or {}) do
            styleDebtRow(row, row.entryId == ledger.selectedId, color, index)
        end
    end
end
local function label(parent, text, x, y, width, template)
    local field = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
    field:SetPoint("TOPLEFT", x, y)
    field:SetWidth(width)
    field:SetJustifyH("LEFT")
    field:SetWordWrap(true)
    field:SetText(text)
    field._ledgerFontObject = template or "GameFontHighlightSmall"
    table.insert(ledgerFonts, field)
    return field
end

local function button(parent, text, width, x, y, callback)
    local control = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate,BackdropTemplate")
    control:SetSize(width, 25)
    control:SetPoint("TOPLEFT", x, y)
    control:SetText(text)
    control:SetScript("OnClick", callback)
    table.insert(ledgerButtons, control)
    return control
end


local function selectionBorder(parent)
    local border = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    border:SetAllPoints()
    border:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    border:SetBackdropBorderColor(1, 0.82, 0, 1)
    return border
end

local function panel(parent, x, y, width, height)
    local frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    frame:SetPoint("TOPLEFT", x, y)
    frame:SetSize(width, height)
    frame:SetBackdrop(LEDGER_BACKDROP)
    frame:SetBackdropBorderColor(0.19, 0.20, 0.22)
    table.insert(ledgerPanels, frame)
    return frame
end

local function confirm(text, callback)
    if not StaticPopupDialogs.CG_LEDGER_CONFIRM then
        StaticPopupDialogs.CG_LEDGER_CONFIRM = {
            text = "%s", button1 = L["Theme_Confirm"], button2 = L["Stats_Cancel"],
            OnAccept = function(_, data) data() end,
            timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
        }
    end
    StaticPopup_Show("CG_LEDGER_CONFIRM", text, nil, callback)
end

function CrossGambling:ShowPaymentLedgerExport(text)
    local frame = self.paymentLedgerExportFrame
    if not frame then
        frame = CreateFrame("Frame", "CrossGamblingLedgerExport", UIParent, "BasicFrameTemplateWithInset,BackdropTemplate")
        self.paymentLedgerExportFrame = frame
        table.insert(ledgerFrames, frame)
        frame.TitleText._ledgerTitle = true
        frame.TitleText._ledgerFontObject = "GameFontNormal"
        table.insert(ledgerFonts, frame.TitleText)
        frame:SetSize(640, 410)
        frame:SetPoint("CENTER")
        frame:SetFrameStrata("DIALOG")
        frame:SetClampedToScreen(true)
        frame:SetMovable(true)
        frame:EnableMouse(true)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", frame.StartMoving)
        frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
        frame.TitleText:SetText(L["Ledger_CopyPaymentLedger"])
        label(frame, L["Ledger_ClickTheTextPressCtrlAThen"], 18, -38, 598)
        local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 20, -68)
        scroll:SetPoint("BOTTOMRIGHT", -38, 20)
        local edit = CreateFrame("EditBox", nil, scroll)
        edit:SetMultiLine(true)
        edit:SetAutoFocus(false)
        edit:SetFontObject("ChatFontNormal")
        edit._ledgerFontObject = "ChatFontNormal"
        table.insert(ledgerFonts, edit)
        edit:SetWidth(580)
        edit:SetScript("OnEscapePressed", function() frame:Hide() end)
        scroll:SetScrollChild(edit)
        frame.edit = edit
        table.insert(UISpecialFrames, "CrossGamblingLedgerExport")
    end
    self:RestylePaymentLedger()
    frame.edit:SetText(text)
    frame:Show()
    frame.edit:SetFocus()
    frame.edit:HighlightText()
end

function CrossGambling:ShowPaymentLedger(playerName, debtId)
    local addon = self
    local frame = self.paymentLedgerFrame
    local debt = debtId and self:GetLedgerEntry(debtId)
    if debtId and not debt then return end
    local searchText = debt and ("#" .. debt.id) or playerName
    local filter = debt and "All" or "Outstanding"
    local historyPlayer = debt and debt.loser or playerName
    if frame then
        if searchText then
            frame.playerFilter = playerName
            frame.historyPlayer = historyPlayer
            frame.filter = filter
            frame.selectedId = debtId
            if debt then frame.recipient = "winner" end
            frame.amount:SetText("")
            frame.feedback:SetText("")
            frame.search:SetText(searchText)
        end
        self:RestylePaymentLedger()
        frame:Show()
        frame:Raise()
        frame:Refresh()
        return
    end
    frame = CreateFrame("Frame", "CrossGamblingPaymentLedger", UIParent, "BasicFrameTemplateWithInset,BackdropTemplate")
    self.paymentLedgerFrame = frame
    table.insert(ledgerFrames, frame)
    frame.TitleText._ledgerTitle = true
    frame.TitleText._ledgerFontObject = "GameFontNormal"
    table.insert(ledgerFonts, frame.TitleText)
    frame:SetSize(728, 480)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame.TitleText:SetText(L["Ledger_PaymentLedger"])
    table.insert(UISpecialFrames, "CrossGamblingPaymentLedger")
    frame.playerFilter = playerName
    frame.historyPlayer = historyPlayer
    frame.filter = filter
    frame.selectedId = debtId
    frame.recipient = "winner"
    frame.rows = {}
    local summaryPanel = panel(frame, 18, -40, 692, 38)
    frame.summary = label(summaryPanel, "", 10, -8, 174)
    frame.debtCount = label(summaryPanel, "", 188, -8, 105)
    frame.winnerSummary = label(summaryPanel, "", 301, -8, 181)
    frame.guildSummary = label(summaryPanel, "", 490, -8, 192)
    for _, field in ipairs({ frame.summary, frame.debtCount, frame.winnerSummary, frame.guildSummary }) do
        field:SetHeight(22)
    end
    label(frame, L["Ledger_SearchPlayerGuildModeOrDebt"], 18, -91, 328)
    local search = CreateFrame("EditBox", nil, frame, "InputBoxTemplate,BackdropTemplate")
    search:SetSize(245, 23)
    search:SetPoint("TOPLEFT", 22, -108)
    search:SetAutoFocus(false)
    search:SetMaxLetters(100)
    search:SetScript("OnEscapePressed", function(control) control:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(control) control:ClearFocus() end)
    frame.search = search
    table.insert(ledgerInputs, search)
    search:SetText(searchText or "")
    frame.filterButtons = {}
    for i, value in ipairs({ "Outstanding", "Paid", "All" }) do
        local filter = value
        frame.filterButtons[filter] = button(frame, filterLabels[filter], 106, 18 + (i - 1) * 111, -140, function()
            frame.filter = filter
            frame:Refresh()
        end)
        local control = frame.filterButtons[filter]
        control._ledgerFilter = filter
        control._ledgerFilterBorder = selectionBorder(control)
    end
    button(frame, L["Ledger_CopyList"], 104, 18, -443, function()
        addon:ShowPaymentLedgerExport(addon:ExportPaymentLedger(search:GetText(), frame.filter, frame.playerFilter))
    end)
    button(frame, L["Ledger_Clear"], 74, 272, -108, function()
        frame.playerFilter = nil
        frame.historyPlayer = nil
        search:SetText("")
        frame:Refresh()
    end)
    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 18, -175)
    scroll:SetSize(328, 252)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(328, 1)
    scroll:SetScrollChild(content)
    frame.empty = label(content, "", 8, -12, 312)
    frame.debtTitle = label(frame, L["Ledger_PaymentDetails"], 381, -93, 329, "GameFontNormal")
    frame.debtTitle:SetHeight(20)
    frame.detail = label(frame, L["Ledger_SelectADebtToRecordAPayment"], 381, -114, 329, "GameFontHighlight")
    frame.detail:SetHeight(30)
    frame.detail:SetJustifyV("TOP")
    frame.detailMeta = label(frame, "", 381, -145, 329)
    frame.detailMeta:SetHeight(19)
    frame.detailMeta:SetJustifyV("TOP")
    local detailTooltip = CreateFrame("Frame", nil, frame)
    detailTooltip:SetPoint("TOPLEFT", 381, -93)
    detailTooltip:SetSize(329, 73)
    detailTooltip:EnableMouse(true)
    detailTooltip:SetScript("OnEnter", function(control)
        local entry = addon:GetLedgerEntry(frame.selectedId)
        if not entry then return end
        GameTooltip:SetOwner(control, "ANCHOR_RIGHT")
        GameTooltip:SetText(L["Ledger_Debt"] .. entry.id .. " - " .. addon:GetLedgerStatusDisplayName(addon:GetLedgerStatus(entry)))
        GameTooltip:AddLine(entry.loser .. L["Common_Owes"] .. addon:FormatMoney(entry.amount) .. L["Ledger_Total"], 1, 1, 1, true)
        GameTooltip:AddLine(L["Ledger_Winner"] .. entry.winner .. " - " .. addon:FormatMoney(entry.winnerAmount), 1, 1, 1, true)
        if entry.guildAmount > 0 then
            GameTooltip:AddLine(L["Ledger_Guild3"] .. entry.guild .. " - " .. addon:FormatMoney(entry.guildAmount), 1, 1, 1, true)
        end
        GameTooltip:AddLine((addon:GetModeDisplayName(entry.mode) or "") .. " - " .. (entry.profile or ""), 1, 0.82, 0, true)
        GameTooltip:AddLine(addon:FormatAuditTimestamp(entry.timestamp), 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    detailTooltip:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.winnerButton = button(frame, L["Ledger_WinnerLabel"], 161, 381, -168, function()
        frame.recipient = "winner"
        frame.amount:SetText("")
        frame.feedback:SetText("")
        frame:RefreshDetails()
    end)
    frame.guildButton = button(frame, L["Ledger_Guild"], 161, 549, -168, function()
        frame.recipient = "guild"
        frame.amount:SetText("")
        frame.feedback:SetText("")
        frame:RefreshDetails()
    end)
    frame.winnerButton.selectionBorder = selectionBorder(frame.winnerButton)
    frame.guildButton.selectionBorder = selectionBorder(frame.guildButton)
    local balancePanel = panel(frame, 381, -199, 329, 52)
    frame.recipientName = label(balancePanel, "", 10, -6, 309)
    frame.recipientName:SetHeight(18)
    frame.balance = label(balancePanel, "", 10, -25, 149)
    frame.balance:SetHeight(24)
    frame.balance:SetJustifyV("TOP")
    frame.remaining = label(balancePanel, "", 170, -25, 149)
    frame.remaining:SetHeight(24)
    frame.remaining:SetJustifyH("RIGHT")
    frame.remaining:SetJustifyV("TOP")
    label(frame, addon:CurrencyText("Ledger_PaymentAmountGold"), 381, -262, 329)
    local amount = CreateFrame("EditBox", nil, frame, "InputBoxTemplate,BackdropTemplate")
    amount:SetSize(112, 24)
    amount:SetPoint("TOPLEFT", 386, -280)
    amount:SetAutoFocus(false)
    amount:SetMaxLetters(addon:IsForeverClient() and 28 or 10)
    amount:SetScript("OnEscapePressed", function(control) control:ClearFocus() end)
    frame.amount = amount
    table.insert(ledgerInputs, amount)
    frame.recordButton = button(frame, L["Ledger_RecordPayment"], 204, 506, -280, function()
        local ok, message = addon:RecordLedgerPayment(frame.selectedId, frame.recipient, amount:GetText())
        if ok then amount:SetText("") amount:ClearFocus() end
        frame.feedback:SetText((ok and "|cff66dd99" or "|cffff7777") .. message .. "|r")
    end)
    amount:SetScript("OnEnterPressed", function() frame.recordButton:Click() end)
    frame.markButton = button(frame, L["Ledger_MarkPaid"], 161, 381, -312, function()
        local entry = addon:GetLedgerEntry(frame.selectedId)
        if not entry then return end
        local id, recipient = entry.id, frame.recipient
        local remaining = addon:GetLedgerBalance(entry, recipient)
        local name = recipient == "winner" and entry.winner or entry.guild
        confirm(L["Ledger_Record"] .. addon:FormatMoney(remaining) .. L["Ledger_PaidBy"] .. entry.loser .. L["Ledger_To"] .. name .. "?", function()
            local current = addon:GetLedgerEntry(id)
            if not current or addon:GetLedgerBalance(current, recipient) ~= remaining then
                frame.feedback:SetText(L["Ledger_BalanceChangedReviewTheDebtAndTry"])
                return
            end
            local ok, message = addon:RecordLedgerPayment(id, recipient, remaining)
            frame.feedback:SetText(message)
            if ok then amount:SetText("") end
        end)
    end)
    frame.undoButton = button(frame, L["Ledger_UndoPayment"], 161, 549, -312, function()
        local entry = addon:GetLedgerEntry(frame.selectedId)
        if not entry then return end
        local payment, index = addon:GetLastLedgerPayment(entry)
        if not payment then return end
        local id = entry.id
        local name = payment.recipient == "winner" and entry.winner or entry.guild
        confirm(L["Ledger_UndoTheLast"] .. addon:FormatMoney(payment.amount) .. L["Ledger_PaymentTo"] .. name .. "?", function()
            local _, message = addon:UndoLedgerPayment(id, index)
            frame.feedback:SetText(message)
        end)
    end)
    for _, control in ipairs({ frame.recordButton, frame.markButton, frame.undoButton }) do
        control:SetScript("OnEnter", function(button)
            local entry = addon:GetLedgerEntry(frame.selectedId)
            if not entry then return end
            GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
            GameTooltip:SetText(L["Ledger_SelectedDebt"] .. entry.id)
            GameTooltip:AddLine(entry.loser .. " -> " .. entry.winner, 1, 1, 1, true)
            GameTooltip:AddLine(button == frame.undoButton and L["Ledger_UndoOnlyTheLatestRecordedPaymentOn"] or L["Ledger_RecordAPaymentOnlyAgainstThisDebt"], 1, 0.82, 0, true)
            GameTooltip:Show()
        end)
        control:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    frame.feedback = label(frame, "", 381, -340, 329)
    frame.feedback:SetHeight(28)
    frame.feedback:SetJustifyV("TOP")
    frame.historyTitle = label(frame, L["Ledger_PlayerPaymentHistory"], 381, -370, 230, "GameFontNormal")
    frame.historyTitle:SetHeight(16)
    label(frame, L["Ledger_ScrollToReview"], 615, -370, 95)
    local historyPanel = panel(frame, 381, -388, 329, 80)
    local history = CreateFrame("ScrollingMessageFrame", nil, historyPanel)
    history:SetPoint("TOPLEFT", 10, -8)
    history:SetSize(309, 68)
    history:SetFontObject(GameFontHighlightSmall)
    table.insert(ledgerFonts, history)
    history:SetJustifyH("LEFT")
    history:SetInsertMode("TOP")
    history:SetFading(false)
    history:EnableMouseWheel(true)
    history:SetScript("OnMouseWheel", function(control, delta)
        if delta > 0 then control:ScrollUp() else control:ScrollDown() end
    end)
    frame.reportButton = button(frame, L["Ledger_ReportDebtsToChat"], 217, 129, -443, function()
        local ok, message
        if addon.ledgerDebtReport then
            ok, message = addon:StopLedgerDebtReport()
        else
            ok, message = addon:ReportPlayerDebts(selectedLedgerPlayer(frame, addon))
        end
        frame.feedback:SetText((ok and "|cff66dd99" or "|cffff7777") .. message .. "|r")
    end)
    frame.reportButton:SetScript("OnEnter", function(control)
        local playerName = selectedLedgerPlayer(frame, addon)
        GameTooltip:SetOwner(control, "ANCHOR_RIGHT")
        if addon.ledgerDebtReport then
            GameTooltip:SetText(L["Ledger_StopDebtReport"])
            GameTooltip:AddLine(L["Ledger_StopSendingTheRemainingReportLines"], 1, 1, 1, true)
            GameTooltip:Show()
            return
        end
        GameTooltip:SetText(L["Ledger_ReportUnpaidDebts"])
        GameTooltip:AddLine(L["Ledger_ListEverything"] .. (playerName or L["Ledger_TheSelectedPlayer"]) .. L["Ledger_StillOwesIncludingGuildPaymentsInThe"], 1, 1, 1, true)
        GameTooltip:AddLine(L["Ledger_IncludesAllTheirDebtsRegardlessOfThis"], 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    frame.reportButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.history = history

    function frame:RefreshPlayerHistory()
        history:Clear()
        local playerName = selectedLedgerPlayer(self, addon)
        self.reportButton:SetEnabled(playerName ~= nil or addon.ledgerDebtReport ~= nil)
        self.reportButton:SetText(addon.ledgerDebtReport and L["Ledger_StopDebtReport2"] or L["Ledger_ReportDebtsToChat"])
        self.historyTitle:SetText(playerName and (L["Ledger_History"] .. ledgerName(playerName)) or L["Ledger_PlayerPaymentHistory"])
        if not playerName then
            history:AddMessage(L["Ledger_SelectAPlayerToSeeAllTheir"], 0.6, 0.6, 0.6)
            return
        end
        local payments = addon:GetPlayerLedgerHistory(playerName)
        history:SetMaxLines(math.max(20, #payments * 3))
        for i = #payments, 1, -1 do
            local payment = payments[i]
            local selected = payment.ledgerId == self.selectedId
            local reference = (selected and L["Ledger_SelectedDebt2"] or L["Ledger_Debt2"]) .. payment.ledgerId .. "|r"
            local color = payment.reversedAt and "|cffaaaaaa" or "|cff66dd99"
            local text = reference .. "  " .. color .. addon:FormatAuditTimestamp(payment.timestamp, true)
                .. "\n" .. ledgerName(payment.payer) .. color .. " -> " .. ledgerName(payment.recipient) .. color .. ": " .. addon:FormatMoney(payment.amount)
            if payment.reversedAt then
                text = text .. L["Ledger_Undone"] .. addon:FormatAuditTimestamp(payment.reversedAt, true)
            end
            history:AddMessage(text .. "|r")
        end
        if #payments == 0 then history:AddMessage(L["Ledger_NoPaymentsRecordedFor"] .. playerName .. L["Ledger_Yet"], 0.6, 0.6, 0.6) end
        history:ScrollToTop()
    end

    function frame:RefreshDetails()
        local entry = addon:GetLedgerEntry(self.selectedId)
        if entry then self.historyPlayer = entry.loser end
        self:RefreshPlayerHistory()
        local controls = { self.winnerButton, self.guildButton, self.recordButton, self.markButton, self.undoButton }
        if not entry then
            self.debtTitle:SetText(L["Ledger_PaymentDetails"])
            self.detail:SetText(L["Ledger_SelectADebtToViewItsPayout"])
            self.detailMeta:SetText("")
            self.recipientName:SetText("")
            self.balance:SetText("")
            self.remaining:SetText("")
            self.winnerButton:SetText(L["Ledger_WinnerLabel"])
            self.guildButton:SetText(L["Ledger_Guild"])
            self.winnerButton:SetWidth(161)
            self.guildButton:SetWidth(161)
            self.winnerButton.selectionBorder:Hide()
            self.guildButton.selectionBorder:Hide()
            self.guildButton:ClearAllPoints()
            self.guildButton:SetPoint("TOPLEFT", 549, -168)
            self.winnerButton:Show()
            self.guildButton:Show()
            for _, control in ipairs(controls) do control:Disable() end
            self.amount:Disable()
            return
        end
        local winnerRemaining, winnerPaid = addon:GetLedgerBalance(entry, "winner")
        local guildRemaining, guildPaid = addon:GetLedgerBalance(entry, "guild")
        self.debtTitle:SetText(string.format(L["Ledger_Debt3"], entry.id, addon:GetLedgerStatusDisplayName(addon:GetLedgerStatus(entry))))
        self.detail:SetText(string.format(L["Ledger_DebtHeadline"], ledgerName(entry.loser), addon:FormatMoney(entry.amount)))
        self.detailMeta:SetText((addon:GetModeDisplayName(entry.mode) or "") .. "  /  " .. (entry.profile or "") .. "  /  " .. addon:FormatAuditTimestamp(entry.timestamp, true))
        if entry.winnerAmount == 0 then self.recipient = "guild" end
        if entry.guildAmount == 0 then self.recipient = "winner" end
        local isWinner = self.recipient == "winner"
        self.winnerButton:SetText((isWinner and "|cffffd100" or "") .. L["Ledger_Winner"] .. addon:FormatMoney(winnerRemaining) .. "|r")
        self.guildButton:SetText((not isWinner and "|cffffd100" or "") .. L["Ledger_Guild3"] .. addon:FormatMoney(guildRemaining) .. "|r")
        self.winnerButton:SetEnabled(entry.winnerAmount > 0)
        self.guildButton:SetEnabled(entry.guildAmount > 0)
        self.winnerButton:SetShown(entry.winnerAmount > 0)
        self.guildButton:SetShown(entry.guildAmount > 0)
        self.winnerButton:SetWidth(entry.guildAmount == 0 and 329 or 161)
        self.guildButton:SetWidth(entry.winnerAmount == 0 and 329 or 161)
        self.winnerButton.selectionBorder:SetShown(isWinner and entry.winnerAmount > 0)
        self.guildButton.selectionBorder:SetShown(not isWinner and entry.guildAmount > 0)
        self.guildButton:ClearAllPoints()
        self.guildButton:SetPoint("TOPLEFT", entry.winnerAmount == 0 and 381 or 549, -168)
        local remaining = isWinner and winnerRemaining or guildRemaining
        local paid = isWinner and winnerPaid or guildPaid
        self.recipientName:SetText(L["Ledger_Paying"] .. ledgerName(isWinner and entry.winner or entry.guild))
        self.balance:SetText(string.format(L["Ledger_RecordedPaidAmount"], addon:FormatMoney(paid)))
        self.remaining:SetText(string.format(L["Ledger_RemainingAmount"], addon:FormatMoney(remaining)))
        self.recordButton:SetEnabled(remaining > 0)
        self.markButton:SetEnabled(remaining > 0)
        if remaining > 0 then self.amount:Enable() else self.amount:Disable() end
        self.undoButton:SetEnabled(addon:GetLastLedgerPayment(entry) ~= nil)
    end

    function frame:Refresh()
        local entries, summary = addon:GetFilteredLedgerEntries(search:GetText(), self.filter, self.playerFilter)
        self.summary:SetText(string.format(L["Ledger_OutstandingAmount"], addon:FormatMoney(summary.outstanding)))
        self.debtCount:SetText(string.format(L["Ledger_DebtCount"], summary.count))
        self.winnerSummary:SetText(L["Ledger_Winner"] .. addon:FormatMoney(summary.winner))
        self.guildSummary:SetText(L["Ledger_Guild3"] .. addon:FormatMoney(summary.guild))
        for _, control in pairs(self.filterButtons) do control:Enable() end
        local selectedVisible = false
        for i, entry in ipairs(entries) do
            if entry.id == self.selectedId then selectedVisible = true end
            local row = self.rows[i]
            if not row then
                row = CreateFrame("Button", nil, content)
                row:SetSize(328, 60)
                row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
                row.background = row:CreateTexture(nil, "BACKGROUND")
                row.background:SetAllPoints()
                row.selectionBorder = selectionBorder(row)
                row.heading = label(row, "", 8, -6, 196, "GameFontHighlight")
                row.heading:SetHeight(15)
                row.heading:SetWordWrap(false)
                row.amount = label(row, "", 208, -6, 112, "GameFontNormal")
                row.amount:SetHeight(15)
                row.amount:SetJustifyH("RIGHT")
                row.recipient = label(row, "", 8, -23, 312)
                row.recipient:SetHeight(15)
                row.recipient:SetWordWrap(false)
                row.meta = label(row, "", 8, -41, 312)
                row.meta:SetHeight(15)
                row.meta:SetWordWrap(false)
                row:SetScript("OnClick", function(control)
                    self.selectedId = control.entryId
                    local selectedEntry = addon:GetLedgerEntry(control.entryId)
                    self.historyPlayer = selectedEntry and selectedEntry.loser or nil
                    self.recipient = "winner"
                    amount:SetText("")
                    self.feedback:SetText("")
                    self:Refresh()
                end)
                self.rows[i] = row
            end
            row.entryId = entry.id
            row:SetPoint("TOPLEFT", 0, -(i - 1) * 64)
            local winnerRemaining = addon:GetLedgerBalance(entry, "winner")
            local guildRemaining = addon:GetLedgerBalance(entry, "guild")
            local status = addon:GetLedgerStatus(entry)
            local color = status == "Paid" and "|cff66dd99" or (status == "Partial" and "|cffffcc66" or "|cffff8888")
            row.heading:SetText(string.format("|cffffd100#%d|r  %s  %s%s|r", entry.id, ledgerName(entry.loser), color, addon:GetLedgerStatusDisplayName(status)))
            row.amount:SetText("|cffffd100" .. addon:FormatMoney(winnerRemaining + guildRemaining) .. "|r")
            local recipient = L["Ledger_Winner"] .. ledgerName(entry.winner)
            if entry.guildAmount > 0 then
                recipient = recipient .. "  /  " .. L["Ledger_Guild3"] .. addon:FormatMoney(guildRemaining)
            end
            row.recipient:SetText(recipient)
            row.meta:SetText("|cffa9adb4" .. (addon:GetModeDisplayName(entry.mode) or "") .. "  /  " .. (entry.profile or "") .. "  /  " .. addon:FormatAuditTimestamp(entry.timestamp, true) .. "|r")
            local color = CGTheme and CGTheme._sideColor or { r = 0.2, g = 0.2, b = 0.2 }
            styleDebtRow(row, entry.id == self.selectedId, color, i)
            row:Show()
        end
        for i = #entries + 1, #self.rows do self.rows[i]:Hide() end
        if not selectedVisible then self.selectedId = nil end
        self.empty:SetText(#entries == 0 and (search:GetText() ~= "" and L["Ledger_NoDebtsMatchThisSearch"] or (self.filter == "Outstanding" and L["Ledger_NoOutstandingDebtsNewHostedGameResults"] or L["Ledger_NoDebtsInThisView"])) or "")
        content:SetHeight(math.max(1, #entries * 64 - 4))
        addon:RestylePaymentLedger()
        self:RefreshDetails()
    end
    search:SetScript("OnTextChanged", function(_, userInput)
        if userInput then
            frame.playerFilter = nil
            frame.historyPlayer = nil
        end
        scroll:SetVerticalScroll(0)
        frame:Refresh()
    end)
    frame:SetScript("OnShow", function() addon:RestylePaymentLedger() frame:Refresh() end)
    frame:Refresh()
    frame:Show()
end

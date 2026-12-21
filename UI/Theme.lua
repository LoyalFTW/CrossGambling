local _, ns = ...
local L = ns.L
local CrossGambling = ns.CG

CGTheme = {}

local addonObject = CrossGambling

for key, color in pairs(ns.slickColorDefaults) do
    CGTheme["_" .. key] = {r = color.r, g = color.g, b = color.b}
end

CGTheme._btnFrames  = {}
CGTheme._btnFontStrings = {}
CGTheme._sideFrames = {}
CGTheme._frameFrames = {}
CGTheme._fontStrings = {}
CGTheme._fontSizeOffsets = {}
CGTheme._borders = {}
CGTheme._dividers = {}
CGTheme._mainFrame  = nil

CGTheme.isSlick = false

local DEFAULT_FONT = "Fonts\\ARIALN.TTF"
local DEFAULT_FONT_FLAGS = ""
local CORNER_TEXTURE = "Interface\\AddOns\\CrossGambling\\Media\\SlickCorner.tga"

local function CreateRoundedShape(frame, layer, inset, radius)
    local textures = {}
    local edge = inset + radius
    local middle = frame:CreateTexture(nil, layer)
    middle:SetColorTexture(1, 1, 1, 1)
    middle:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -edge)
    middle:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, edge)
    textures[#textures + 1] = middle
    local top = frame:CreateTexture(nil, layer)
    top:SetColorTexture(1, 1, 1, 1)
    top:SetPoint("TOPLEFT", frame, "TOPLEFT", edge, -inset)
    top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -edge, -inset)
    top:SetHeight(radius)
    textures[#textures + 1] = top
    local bottom = frame:CreateTexture(nil, layer)
    bottom:SetColorTexture(1, 1, 1, 1)
    bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", edge, inset)
    bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -edge, inset)
    bottom:SetHeight(radius)
    textures[#textures + 1] = bottom

    local corners = {
        { "TOPLEFT", inset, -inset, 0, 1, 0, 1 },
        { "TOPRIGHT", -inset, -inset, 1, 0, 0, 1 },
        { "BOTTOMLEFT", inset, inset, 0, 1, 1, 0 },
        { "BOTTOMRIGHT", -inset, inset, 1, 0, 1, 0 },
    }
    for _, corner in ipairs(corners) do
        local texture = frame:CreateTexture(nil, layer)
        texture:SetTexture(CORNER_TEXTURE)
        texture:SetSize(radius, radius)
        texture:SetPoint(corner[1], frame, corner[1], corner[2], corner[3])
        texture:SetTexCoord(corner[4], corner[5], corner[6], corner[7])
        textures[#textures + 1] = texture
    end
    return textures
end

local function TintShape(shape, r, g, b, a)
    for _, texture in ipairs(shape) do
        texture:SetVertexColor(r, g, b, a or 1)
    end
end

function CGTheme:StyleRounded(frame, radius)
    if frame._cgRounded then return end
    frame:SetBackdrop(nil)
    frame._cgRounded = {
        border = CreateRoundedShape(frame, "BACKGROUND", 0, radius),
        fill = CreateRoundedShape(frame, "BORDER", 1, radius - 1),
    }
end

function CGTheme:SetFill(frame, r, g, b, a)
    if frame._cgRounded then
        TintShape(frame._cgRounded.fill, r, g, b, a)
    else
        frame:SetBackdropColor(r, g, b, a or 1)
    end
end

function CGTheme:SetBorder(frame, r, g, b, a)
    if frame._cgRounded then
        TintShape(frame._cgRounded.border, r, g, b, a)
    else
        frame:SetBackdropBorderColor(r, g, b, a or 1)
    end
end

local function NormalizeFontFlags(flags)
    if flags == nil or flags == false then
        return DEFAULT_FONT_FLAGS
    end

    if type(flags) ~= "string" then
        return DEFAULT_FONT_FLAGS
    end

    local normalized = flags:upper():gsub("%s+", "")
    if normalized == "" or normalized == "NONE" then
        return ""
    end

    local tokens = {}
    for token in normalized:gmatch("[^,]+") do
        tokens[token] = true
    end

    local hasMono = tokens.MONOCHROME and true or false
    local hasThick = tokens.THICKOUTLINE and true or false
    local hasOutline = hasThick or tokens.OUTLINE

    if hasThick then
        return hasMono and "THICKOUTLINE, MONOCHROME" or "THICKOUTLINE"
    end
    if hasOutline then
        return hasMono and "OUTLINE, MONOCHROME" or "OUTLINE"
    end
    if hasMono then
        return "MONOCHROME"
    end

    return DEFAULT_FONT_FLAGS
end

function CGTheme:GetFontPath()
    local a = addonObject
    local db = a and a.db and a.db.global
    if not db then return DEFAULT_FONT end

    if type(db.fontMediaPath) == "string" and db.fontMediaPath ~= "" then
        return db.fontMediaPath
    end

    local lsm = LibStub and LibStub:GetLibrary("LibSharedMedia-3.0", true)
    if lsm and db.fontMedia then
        local path = lsm:Fetch(lsm.MediaType.FONT, db.fontMedia, true)
        if type(path) == "string" and path ~= "" then
            return path
        end
    end

    if type(STANDARD_TEXT_FONT) == "string" and STANDARD_TEXT_FONT ~= "" and STANDARD_TEXT_FONT:lower() ~= "fonts\\frizqt__.ttf" then
        return STANDARD_TEXT_FONT
    end

    return DEFAULT_FONT
end

function CGTheme:GetFontSize()
    local a = addonObject
    return (a and a.db and a.db.global and a.db.global.uiFontSize) or 12
end

function CGTheme:GetFontFlags()
    local a = addonObject
    local flags = a and a.db and a.db.global and a.db.global.fontFlags
    return NormalizeFontFlags(flags)
end

function CGTheme:RegisterBtn(frame)
    table.insert(self._btnFrames, frame)
    self:SetFill(frame, self._buttonColor.r, self._buttonColor.g, self._buttonColor.b)
    if frame._cgRounded and frame:GetObjectType() == "Button" and not frame._cgRoundedHover then
        frame._cgRoundedHover = true
        frame:EnableMouse(true)
        frame:RegisterForClicks("LeftButtonUp")
        frame:HookScript("OnEnter", function(button)
            local highlight = button:GetHighlightTexture()
            if highlight then highlight:SetAlpha(0) end
            local color = self._buttonColor
            self:SetFill(button, math.min(1, color.r + 0.045), math.min(1, color.g + 0.045), math.min(1, color.b + 0.045))
        end)
        frame:HookScript("OnLeave", function(button)
            local color = self._buttonColor
            self:SetFill(button, color.r, color.g, color.b)
        end)
    end
    if frame and frame.GetFontString then
        local fs = frame:GetFontString()
        if fs then
            table.insert(self._btnFontStrings, fs)
            fs:SetFont(self:GetFontPath(), self:GetFontSize(), self:GetFontFlags())
            fs:SetTextColor(self._fontColor.r, self._fontColor.g, self._fontColor.b)
        end
    end
end

function CGTheme:RegisterSide(frame)
    table.insert(self._sideFrames, frame)
    self:SetFill(frame, self._sideColor.r, self._sideColor.g, self._sideColor.b)
end

function CGTheme:RegisterFrame(frame)
    table.insert(self._frameFrames, frame)
    self:SetFill(frame, self._frameColor.r, self._frameColor.g, self._frameColor.b)
end

function CGTheme:RegisterBorder(frame, accent)
    self._borders[frame] = accent and self._frameBorderColor or self._borderColor
    local color = self._borders[frame]
    self:SetBorder(frame, color.r, color.g, color.b)
end

function CGTheme:RegisterFont(fontString, sizeOffset)
    table.insert(self._fontStrings, fontString)
    if sizeOffset then self._fontSizeOffsets[fontString] = sizeOffset end
    if fontString and fontString.SetTextColor then
        fontString:SetTextColor(self._fontColor.r, self._fontColor.g, self._fontColor.b)
        fontString:SetFont(self:GetFontPath(), self:GetFontSize() + (self._fontSizeOffsets[fontString] or 0), self:GetFontFlags())
    end
end

function CGTheme:RegisterDivider(texture)
    table.insert(self._dividers, texture)
    local color = self._borderColor
    texture:SetColorTexture(color.r, color.g, color.b, 0.8)
end

function CGTheme:CreateHeader(parent, text, rightInset)
    local header = CreateFrame("Frame", nil, parent)
    header:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, -4)
    header:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -10, -4)
    header:SetHeight(24)
    local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", header, "LEFT", 0, 0)
    title:SetPoint("RIGHT", header, "RIGHT", -(rightInset or 0), 0)
    title:SetJustifyH("LEFT")
    title:SetText(text)
    self:RegisterFont(title, 2)
    local divider = header:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    divider:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    divider:SetHeight(1)
    self:RegisterDivider(divider)
    return header, title
end

function CGTheme:RegisterMain(frame)
    self._mainFrame = frame
    self:RegisterBorder(frame, true)
end

function CGTheme:ClearRegistry()
    self._btnFrames  = {}
    self._btnFontStrings = {}
    self._sideFrames = {}
    self._frameFrames = {}
    self._fontStrings = {}
    self._fontSizeOffsets = {}
    self._borders = {}
    self._dividers = {}
    self._mainFrame  = nil
end

function CGTheme:GetTheme()
    local a = addonObject
    if a and a.db then return a.db.global.theme or "Slick" end
    return "Slick"
end

function CGTheme:Init()
    local theme = self:GetTheme()
    self.isSlick = (theme == "Slick")
    CGOptions:Rebuild(self.isSlick)
end

function CGTheme:Switch(name)
    local a = addonObject
    if not a or not a.db then return end

    a.db.global.theme = name
    self.isSlick = (name == "Slick")

    local framesToHide = {
        "CrossGamblingSlick",
        "CrossGamblingClassic",
        "CrossGamblingTheme",
        "CrossGamblingAuditLogFrame",
        "CGRightMenuChat",
        "CGRightMenu",
    }
    for _, fname in ipairs(framesToHide) do
        local f = _G[fname]
        if f and f.Hide then f:Hide() end
    end

    if a.auditFrame then
        a.auditFrame:Hide()
        a.auditFrame = nil
    end

    if a.statProfilesFrame then a.statProfilesFrame:Hide() end

    self:ClearRegistry()
    a.uiBuilt = false

    if name == "Slick" then
        a:DrawMainEvents()
    else
        a:DrawMainEvents2()
    end

    a.uiBuilt = true

    self:LoadColors()

    if a.RestylePaymentLedger then a:RestylePaymentLedger() end
    if a.RestylePlayerCard then a:RestylePlayerCard() end

    local activeFrame = _G[name == "Slick" and "CrossGamblingSlick" or "CrossGamblingClassic"]
    if activeFrame then activeFrame:Show() end

    DEFAULT_CHAT_FRAME:AddMessage(L["Theme_SwitchedTo"] .. (name == "Slick" and L["Theme_Slick"] or L["Mode_Classic"]) .. L["Theme_MessageSuffix"])
end

function CGTheme:ApplyColors()
    if self._mainFrame then
        self:SetFill(self._mainFrame, self._frameColor.r, self._frameColor.g, self._frameColor.b)
    end
    for _, f in ipairs(self._frameFrames) do
        self:SetFill(f, self._frameColor.r, self._frameColor.g, self._frameColor.b)
    end
    for _, f in ipairs(self._btnFrames) do
        self:SetFill(f, self._buttonColor.r, self._buttonColor.g, self._buttonColor.b)
    end
    for _, f in ipairs(self._sideFrames) do
        self:SetFill(f, self._sideColor.r, self._sideColor.g, self._sideColor.b)
    end
    for frame, color in pairs(self._borders) do
        self:SetBorder(frame, color.r, color.g, color.b)
    end
    for _, divider in ipairs(self._dividers) do
        local color = self._borderColor
        divider:SetColorTexture(color.r, color.g, color.b, 0.8)
    end
    for _, fs in ipairs(self._fontStrings) do
        if fs and fs.SetTextColor then
            fs:SetTextColor(self._fontColor.r, self._fontColor.g, self._fontColor.b)
            fs:SetFont(self:GetFontPath(), self:GetFontSize() + (self._fontSizeOffsets[fs] or 0), self:GetFontFlags())
        end
    end
    for _, fs in ipairs(self._btnFontStrings) do
        if fs and fs.SetTextColor then
            fs:SetFont(self:GetFontPath(), self:GetFontSize() + (self._fontSizeOffsets[fs] or 0), self:GetFontFlags())
            fs:SetTextColor(self._fontColor.r, self._fontColor.g, self._fontColor.b)
        end
    end
    if CGChat and CGChat.RefreshFont then CGChat:RefreshFont() end
    if addonObject.RestylePaymentLedger then addonObject:RestylePaymentLedger() end
    if addonObject.RestylePlayerCard then addonObject:RestylePlayerCard() end
end

function CGTheme:LoadColors()
    local a = addonObject
    if not a or not a.db or not a.db.global.colors then return end

    a.db.global.uiFontSize = a.db.global.uiFontSize or 12
    a.db.global.chatFontSize = a.db.global.chatFontSize or a.db.global.fontvalue or 12
    if a.db.global.fontvalue == 14 and a.db.global.chatFontSize == 14 then
        a.db.global.fontvalue = 12
        a.db.global.chatFontSize = 12
    end
    if a.db.global.uiFontSize == 14 then
        a.db.global.uiFontSize = 12
    end

    local c = a.db.global.colors
    if a.db.global.slickOriginalPaletteMigrated then
        local temporaryPalette = {frameColor = 69, buttonColor = 43, sideColor = 43, fontColor = 220, borderColor = 0, frameBorderColor = 0}
        for key, value in pairs(temporaryPalette) do
            local color = c[key]
            local component = value / 255
            if color and math.abs(color.r - component) < 0.000001 and math.abs(color.g - component) < 0.000001 and math.abs(color.b - component) < 0.000001 then
                local default = ns.slickColorDefaults[key]
                c[key] = {r = default.r, g = default.g, b = default.b}
            end
        end
        a.db.global.slickOriginalPaletteMigrated = nil
    end
    if not a.db.global.slickNeutralBorderMigrated then
        local border = c.frameBorderColor
        if border and border.r == 1 and border.g == 0.55 and border.b == 0.13 then
            local default = ns.slickColorDefaults.frameBorderColor
            c.frameBorderColor = {r = default.r, g = default.g, b = default.b}
        end
        a.db.global.slickNeutralBorderMigrated = true
    end
    c.chatFontColor = c.chatFontColor or {r = c.fontColor.r, g = c.fontColor.g, b = c.fontColor.b}
    for key, default in pairs(ns.slickColorDefaults) do
        local color = c[key] or default
        local target = self["_" .. key]
        target.r, target.g, target.b = color.r, color.g, color.b
    end

    self:ApplyColors()
end

function CGTheme:SaveColors()
    local a = addonObject
    if not a or not a.db then return end
    local c = a.db.global.colors
    c.chatFontColor = c.chatFontColor or {r = self._fontColor.r, g = self._fontColor.g, b = self._fontColor.b}
    for key in pairs(ns.slickColorDefaults) do
        local color = self["_" .. key]
        c[key] = {r = color.r, g = color.g, b = color.b}
    end
end

function CGTheme:SetFontColor(r, g, b)
    self._fontColor.r, self._fontColor.g, self._fontColor.b = r, g, b
    self:ApplyFont()
end

function CGTheme:ApplyFont()
    for _, fs in ipairs(self._fontStrings) do
        if fs and fs.SetTextColor then
            fs:SetTextColor(self._fontColor.r, self._fontColor.g, self._fontColor.b)
            fs:SetFont(self:GetFontPath(), self:GetFontSize() + (self._fontSizeOffsets[fs] or 0), self:GetFontFlags())
        end
    end
    for _, fs in ipairs(self._btnFontStrings) do
        if fs and fs.SetTextColor then
            fs:SetFont(self:GetFontPath(), self:GetFontSize(), self:GetFontFlags())
            fs:SetTextColor(self._fontColor.r, self._fontColor.g, self._fontColor.b)
        end
    end
    if CGChat and CGChat.RefreshFont then CGChat:RefreshFont() end
    if addonObject.RestylePaymentLedger then addonObject:RestylePaymentLedger() end
    if addonObject.RestylePlayerCard then addonObject:RestylePlayerCard() end
end

function CGTheme:GetFontColor()
    return self._fontColor.r, self._fontColor.g, self._fontColor.b
end

function CGTheme:OpenColorPicker(r, g, b, onAccept, onCancel)
    ColorPickerFrame:Hide()
    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({
            swatchFunc  = function()
                local nr, ng, nb = ColorPickerFrame:GetColorRGB()
                onAccept(nr, ng, nb)
            end,
            cancelFunc  = function(prev)
                if prev then onCancel(prev.r, prev.g, prev.b) end
            end,
            hasOpacity  = false,
            r = r, g = g, b = b, opacity = 1,
        })
    else
        ColorPickerFrame.func = function()
            local nr, ng, nb = ColorPickerFrame:GetColorRGB()
            onAccept(nr, ng, nb)
        end
        ColorPickerFrame.cancelFunc = function()
            onCancel(r, g, b)
        end
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame:SetColorRGB(r, g, b)
        ColorPickerFrame:Show()
    end
end

function CGTheme:ChangeColor(element)
    if element == "resetColors" then
        for key, default in pairs(ns.slickColorDefaults) do
            local color = self["_" .. key]
            color.r, color.g, color.b = default.r, default.g, default.b
        end
        local a = addonObject
        if a and a.db and a.db.global and a.db.global.colors then
            local color = ns.slickColorDefaults.fontColor
            a.db.global.colors.chatFontColor = {r = color.r, g = color.g, b = color.b}
        end
        self:ApplyColors()
        self:SaveColors()
        return
    end

    local color
    if     element == "frame"     then color = self._frameColor
    elseif element == "buttons"   then color = self._buttonColor
    elseif element == "sidecolor" then color = self._sideColor
    elseif element == "fontcolor" then color = self._fontColor
    elseif element == "bordercolor" then color = self._borderColor
    elseif element == "framebordercolor" then color = self._frameBorderColor
    else return end

    self:OpenColorPicker(
        color.r, color.g, color.b,
        function(nr, ng, nb)
            color.r, color.g, color.b = nr, ng, nb
            self:ApplyColors()
            self:SaveColors()
        end,
        function(or2, og, ob)
            color.r, color.g, color.b = or2, og, ob
            self:ApplyColors()
            self:SaveColors()
        end
    )
end

function LoadColor()    CGTheme:LoadColors()  end
function SaveColor()    CGTheme:SaveColors()  end

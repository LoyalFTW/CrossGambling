
local ADDON_NAME, ns = ...
local L = ns.L
local CrossGambling = ns.CG
local addonObject = CrossGambling
local F = _G.Foundry_1_0
local chatMethods = { "PARTY", "RAID", "GUILD" }
local uiThemes = { "Classic", "Slick" }

local DEFAULT_WAGER = 1000
local DEFAULT_HOUSE_CUT = 10

ns.slickColorDefaults = {
    frameColor = {r = 0.075, g = 0.085, b = 0.10},
    buttonColor = {r = 0.18, g = 0.19, b = 0.21},
    sideColor = {r = 0.08, g = 0.09, b = 0.105},
    fontColor = {r = 0.94, g = 0.94, b = 0.95},
    borderColor = {r = 0.30, g = 0.32, b = 0.35},
    frameBorderColor = {r = 0.38, g = 0.40, b = 0.43},
}

local defaults = {
    global = {
        minimap = {
            hide = false,
            showInCompartment = true,
        },
        wager = DEFAULT_WAGER,
        minWager = 1,
        maxWager = 1000000,
        testingMode = false,
        houseCut = DEFAULT_HOUSE_CUT,
        colors = ns.slickColorDefaults,
        themechoice = 1,
        theme = uiThemes[2],
        stats = {},
        deathrollStats = {},
        modeStats = {},
        playerCardStats = {},
        statProfiles = {},
        activeStatProfile = "General",
        statProfilesInitialized = false,
        housestats = 0,
        joinstats = {},
        altStats = {},
        scale = 1,
        scalevalue = 1,
        slickPosition = {},
        themePickerPosition = {},
        slickChatSize = {width = 220, height = 218},
        slickNeutralBorderMigrated = false,
        fontvalue = 14,
        bans = {},
        auditLog = {},
        auditRetention = 30,
        auditMaxEntries = 500,
        paymentLedger = { version = 1, nextId = 1, entries = {} },
        suspendChatEventsInCombat = true,
        doubleOrNothingEnabled = false,
    },
}

local LEGACY_DB_KEYS = {
    "global", "profiles", "profileKeys", "namespaces",
    "char", "realm", "class", "race", "faction", "factionrealm", "factionrealmregion", "locale",
}

local function ReclaimGlobalFromSavedVariables()
    local saved = _G.CrossGambling
    _G.CrossGambling = addonObject

    if saved == addonObject or type(saved) ~= "table" then
        return
    end

    local current = _G.CrossGamblingDB
    if type(current) == "table" and next(current) ~= nil then
        return
    end

    local migrated = {}
    for _, key in ipairs(LEGACY_DB_KEYS) do
        if type(saved[key]) == "table" then
            migrated[key] = saved[key]
        end
    end

    if next(migrated) ~= nil then
        _G.CrossGamblingDB = migrated
    end
end

function CrossGambling:NewGameState()
    local defaultMode = (self.modeListOrder and self.modeListOrder[1]) or "Classic"

    return {
        chatMethod = chatMethods[1],
        mode = defaultMode,
        state = "START",
        chatframeOption = true,
        realmFilter = false,
        house = false,
        host = false,
        hostName = nil,
        sessionId = nil,
        protocolVersion = nil,
        rosterRevision = 0,
        liveRevision = 0,
        wager = nil,
        houseCut = nil,
        players = {},
        playerIndexByName = nil,
        PlayerName = self:GetUnitPlayerName("player"),
        PlayerClass = select(2, UnitClass("player")),
        result = nil,
        doubleOrNothingEnabled = false,
        doubleOrNothing = nil,
        playerCardOutcome = nil,
        playerCardCommitted = false,
        sessionStats = {},
    }
end

function CrossGambling:InitDB()
    ReclaimGlobalFromSavedVariables()

    self.db = F.DB:New({
        name = ADDON_NAME,
        sv = "CrossGamblingDB",
        defaults = defaults,
        defaultProfile = true,
        realmKey = self:GetForeverRuleset(),
    })
    local global = self.db.global
    if self:IsForeverClient() and not global.copperAmounts then
        self:ScaleStatMoney(global, 10000)
        local ledger = global.paymentLedger
        for _, entry in ipairs(ledger and ledger.entries or {}) do
            for _, field in ipairs({ "amount", "winnerAmount", "guildAmount" }) do
                if type(entry[field]) == "number" then entry[field] = entry[field] * 10000 end
            end
            for _, payment in ipairs(entry.payments or {}) do
                if type(payment.amount) == "number" then payment.amount = payment.amount * 10000 end
            end
        end
        for _, entry in ipairs(global.auditLog or {}) do
            for _, field in ipairs({ "amount", "winnerAmount", "guildAmount", "originalAmount", "finalAmount",
                "oldAmount", "addedAmount", "newAmount", "oldDeathrollAmount", "statsAdded",
                "deathrollStatsAdded", "pointsRemoved", "deathrollStatsRemoved" }) do
                if type(entry[field]) == "number" then entry[field] = math.floor(entry[field] * 10000 + 0.5) end
            end
        end
        if global.wager ~= DEFAULT_WAGER then
            global.foreverWager = global.wager
            global.wagerCurrency = "g"
        end
        global.copperAmounts = true
    end
    self.game = self:NewGameState()
    self:EnsureStatProfiles()
    self:EnsurePaymentLedger()
    self:RebuildBanCache()
end


function CrossGambling:GetWagerLimits()
    local global = self.db and self.db.global
    return (global and global.minWager) or 1, (global and global.maxWager) or 1000000
end

function CrossGambling:ValidateWager(value)
    local minWager, maxWager = self:GetWagerLimits()
    return self:ClampInteger(value, minWager, maxWager)
end

local wagerFactors = { g = 10000, s = 100, c = 1 }

function CrossGambling:ValidateWagerCurrency(currency, amount)
    local factor = wagerFactors[currency]
    if type(amount) == "number" and factor and amount % factor == 0 then return currency end
end

function CrossGambling:FormatWager(amount, currency)
    if not self:IsForeverClient() then return self:addCommas(amount) end
    if not self:ValidateWagerCurrency(currency, amount) then return self:FormatMoney(amount) end
    local suffix = currency == "g" and L["Common_GoldSuffix"]
        or currency == "s" and L["Currency_SilverSuffix"] or L["Currency_CopperSuffix"]
    return self:addCommas(amount / wagerFactors[currency]) .. suffix
end

function CrossGambling:GetWagerCurrency()
    local currency = self.db.global.wagerCurrency
    return wagerFactors[currency] and currency or "s"
end

function CrossGambling:GetConfiguredWagerAmount()
    if self:IsForeverClient() then
        local _, maximum = self:GetWagerLimits()
        local factor = wagerFactors[self:GetWagerCurrency()]
        return self:ClampInteger(self.db.global.foreverWager or 50, 1, math.max(1, math.floor(maximum / factor)))
    end
    return self.db.global.wager or DEFAULT_WAGER
end

function CrossGambling:GetConfiguredWager()
    local amount = self:GetConfiguredWagerAmount()
    if self:IsForeverClient() then
        return amount * wagerFactors[self:GetWagerCurrency()]
    end
    return amount
end

function CrossGambling:GetWager()
    if self.game and self.game.wager then
        return self.game.wager
    end

    return self:GetConfiguredWager()
end

function CrossGambling:GetWagerUnit()
    if not self:IsForeverClient() then return 1 end
    if self.game and self.game.wager then
        return wagerFactors[self.game.wagerCurrency] or 1
    end
    return wagerFactors[self:GetWagerCurrency()]
end

function CrossGambling:GetWagerRollAmount()
    return self:GetWager() / self:GetWagerUnit()
end

function CrossGambling:GetWagerRollCeiling()
    local wager = self:GetWagerRollAmount()
    return self:IsForeverClient() and math.max(2, wager) or wager
end

function CrossGambling:SetWager(value)
    if not self.db or not self.db.global then
        return
    end

    local normalizedValue
    if self:IsForeverClient() then
        local _, maximum = self:GetWagerLimits()
        local factor = wagerFactors[self:GetWagerCurrency()]
        if type(value) == "number" or self:TrimInput(value):match("^%d+$") then
            normalizedValue = self:ClampInteger(value, 1, math.max(1, math.floor(maximum / factor)))
        end
        normalizedValue = normalizedValue or self:GetConfiguredWagerAmount()
        self.db.global.foreverWager = normalizedValue
    else
        normalizedValue = self:ValidateWager(value) or self:GetConfiguredWagerAmount()
        self.db.global.wager = normalizedValue
    end

    if self.wagerInput then
        self.wagerInput:SetText(tostring(normalizedValue))
    end
end


function CrossGambling:NormalizeHouseCutValue(value)
    return self:ClampInteger(value, 0, 100)
end

function CrossGambling:GetHouseCut()
    if self.game and self.game.houseCut then
        return self.game.houseCut
    end

    return (self.db and self.db.global and self.db.global.houseCut) or DEFAULT_HOUSE_CUT
end

function CrossGambling:SetHouseCut(value)
    if not self.db or not self.db.global then
        return
    end

    local normalizedValue = self:NormalizeHouseCutValue(value) or self.db.global.houseCut or DEFAULT_HOUSE_CUT
    self.db.global.houseCut = normalizedValue

    if self.guildPercentInput then
        self.guildPercentInput:SetText(tostring(normalizedValue))
    end
end


function CrossGambling:GetJoinWords()
    local global = self.db and self.db.global
    local joinWord = (global and global.joinWord) or "1"
    local leaveWord = (global and global.leaveWord) or "-1"
    return joinWord, leaveWord
end


function CrossGambling:IsTestingMode()
    return self.db and self.db.global and self.db.global.testingMode == true
end

function CrossGambling:SetTestingMode(info, args)
    if not self.db or not self.db.global then
        return
    end

    local value = self:TrimInput(args):lower()
    if value == "on" then
        self.db.global.testingMode = true
    elseif value == "off" then
        self.db.global.testingMode = false
    else
        self:Print(L["Settings_UsageCgTestingOnOffCurrently"] .. (self.db.global.testingMode and L["Settings_ON"] or L["Settings_OFF"]) .. ")")
        return
    end

    self:Print(L["Settings_TestingModeIsNow"] .. (self.db.global.testingMode and L["Settings_ON"] or L["Settings_OFF"]) .. ".")
end


function CrossGambling:RebuildBanCache()
    self.banLookup = {}

    local bans = self.db and self.db.global and self.db.global.bans
    if not bans then
        return
    end

    for i = 1, #bans do
        local normalizedName = self:NormalizePlayerName(bans[i])
        if normalizedName then
            self.banLookup[normalizedName] = true
        end
    end
end

function CrossGambling:IsPlayerBanned(playerName)
    local normalizedPlayerName = self:NormalizePlayerName(playerName)
    if not normalizedPlayerName then
        return false
    end

    if not self.banLookup then
        self:RebuildBanCache()
    end

    return self.banLookup[normalizedPlayerName] == true
end

function CrossGambling:banPlayer(info, playerName)
    playerName = self:ParsePlayerNameArguments(playerName, 1)
    if not playerName then
        self:Print(L["Settings_ErrorNoNameProvided"])
        return
    end

    if self:IsPlayerBanned(playerName) then
        self:Print(playerName .. L["Settings_UnableToAddToBanListUser"])
        return
    end

    table.insert(self.db.global.bans, playerName)
    self:RebuildBanCache()

    local shortName = self:ShortPlayerName(playerName)
    if self.game and self.game.host then
        self:RemovePlayer(shortName)
        if self:unregisterPlayer(shortName) then
            self:SendLiveRosterMessage("R", shortName)
            self:QueueStateBroadcast()
        end
    else
        self:RemovePlayer(shortName)
        self:unregisterPlayer(shortName)
    end

    self:Print(playerName .. L["Settings_HasBeenAddedToTheBanList"])
end

function CrossGambling:unbanPlayer(info, playerName)
    playerName = self:ParsePlayerNameArguments(playerName, 1)
    if not playerName then
        self:Print(L["Settings_ErrorNoNameProvided"])
        return
    end

    local normalizedPlayerName = self:NormalizePlayerName(playerName)
    local bans = self.db.global.bans
    for i = 1, #bans do
        if self:NormalizePlayerName(bans[i]) == normalizedPlayerName then
            table.remove(bans, i)
            self:RebuildBanCache()
            self:Print(playerName .. L["Settings_HasBeenRemovedFromTheBanList"])
            return
        end
    end

    self:Print(playerName .. L["Settings_IsNotCurrentlyBanned"])
end

function CrossGambling:listBans(info)
    local bans = self.db.global.bans
    if #bans == 0 then
        self:Print(L["Settings_ThereAreNoBansCurrently"])
        return
    end

    for _, ban in ipairs(bans) do
        DEFAULT_CHAT_FRAME:AddMessage(string.format("%s %s", "...", tostring(ban)))
    end
    self:Print(L["Settings_TheCurrentBansToUnbanUseCg"])
end

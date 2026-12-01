local _, ns = ...
local L = ns.L
local CrossGambling = ns.CG


function CrossGambling:ResetGameState(preserveSession)
    local game = self.game
    local sessionId = preserveSession and game.sessionId or nil
    local protocolVersion = preserveSession and game.protocolVersion or nil

    self:UnregisterEvent("CHAT_MSG_SYSTEM")
    self:UnRegisterChatEvents()
    self.chatEventsSuspendedForCombat = false

    game.state = "START"
    game.host = false
    game.hostName = nil
    game.sessionId = sessionId
    game.protocolVersion = protocolVersion
    game.rosterRevision = 0
    game.liveRevision = 0
    game.wager = nil
    game.wagerCurrency = nil
    game.houseCut = nil
    game.result = nil
    game.doubleOrNothingEnabled = false
    game.doubleOrNothing = nil
    game.completedDoubleOrNothing = nil
    game.playerCardOutcome = nil
    game.playerCardCommitted = false
    game.botTest = nil
    game.highlow = nil
    game.deathroll = nil
    game.elimination = nil
    game.hotpotato = nil
    game.overunder = nil
    self.syncCandidate = nil
    self.snapshotBuffers = nil
    self:ResetPlayers()
end

function CrossGambling:HostNewGame()
    local game = self.game
    local global = self.db.global

    if not self:CanSendToChannel(game.chatMethod) then
        self:Print(self:GetUnavailableChannelMessage(game.chatMethod))
        return false
    end

    if game.doubleOrNothing then
        local requestedMode = game.mode
        game.mode = game.doubleOrNothing.mode or game.mode
        self:SettleDoubleOrNothing(game.doubleOrNothing.amount, L["Game_DoubleOrNothingEndedByTheHost"])
        game.mode = requestedMode
    end

    if game.state ~= "START" then
        self:ResetGameState()
    end

    game.sessionId = self:NewSessionId()
    game.protocolVersion = self:GetCommProtocolVersion()
    game.host = true
    game.hostName = game.PlayerName
    game.wager = self:GetConfiguredWager()
    game.wagerCurrency = self:IsForeverClient() and self:GetWagerCurrency() or nil
    game.houseCut = global.houseCut
    game.doubleOrNothingEnabled = global.doubleOrNothingEnabled == true
    game.rosterRevision = 0
    game.liveRevision = 0
    self:ResetPlayers()
    self:ClearCompletedGameBoard()

    if CGCall["R_NewGame"] then
        CGCall["R_NewGame"]()
    end

    game.state = "REGISTER"
    self:RegisterChatEvents()
    self:GameStart()
    self:RefreshWagerControls()

    local summary = string.format(self:CurrencyText("Game_ModeAndWager"), self:GetModeDisplayName(game.mode), self:FormatWager(game.wager, game.wagerCurrency))
    if game.house then
        summary = summary .. string.format(L["Game_HouseCut"], game.houseCut)
    end
    self:Announce(summary)

    self:SendMsg("R_NewGame")
    self:SendMsg("New_Game")
    self:SendMsg("SET_WAGER", game.wagerCurrency and (game.wager .. "|" .. game.wagerCurrency) or game.wager)
    self:SendMsg("GAME_MODE", game.mode)
    self:SendMsg("Chat_Method", game.chatMethod)
    self:SendMsg("SET_HOUSE", game.houseCut)
    self:SendMsg("HOST_NAME", game.PlayerName)
    self:SendLiveRosterMessage("N")
    self:QueueStateBroadcast()
    return true
end

function CrossGambling:GameStart()
    local handled = self:DispatchModeHook("OnStart")
    if not handled then
        local joinWord, leaveWord = self:GetJoinWords()
        self:Announce(string.format(L["Game_RegistrationOpened"], joinWord, leaveWord))
    end
end

function CrossGambling:RegisterGame(text, playerName, fullName)
    local joinWord, leaveWord = self:GetJoinWords()
    local lowered = self:TrimInput(text):lower()

    if lowered == joinWord:lower() then
        if self:IsPlayerBanned(playerName) then
            self:Announce(L["Game_Sorry"] .. playerName .. L["Game_YouReBanned"])
            return
        end

        if self:getPlayerByName(playerName) then
            return
        end

        local mode = self:GetCurrentMode()
        if mode and mode.maxPlayers and #self.game.players >= mode.maxPlayers then
            self:Announce(L["Game_ThisGameModeIsFull"] .. mode.maxPlayers .. L["Game_Max"])
            return
        end

        local handled, allowed = self:DispatchModeHook("OnPlayerJoin", playerName)
        if handled and allowed == false then
            return
        end

        if self.game.realmFilter == true and self:CheckRealm(fullName or playerName) == 0 then
            self:Announce(L["Game_YouAreNotOn"] .. GetRealmName() .. L["Game_YouAreNotEligibleToJoinThis"])
            return
        end

        if self:registerPlayer(playerName) then
            self:AddPlayer(playerName)
            self:SendLiveRosterMessage("A", playerName)
            self:QueueStateBroadcast()
        end

    elseif lowered == leaveWord:lower() then
        if self:getPlayerByName(playerName) then
            self:RemovePlayer(playerName)
            if self:unregisterPlayer(playerName) then
                self:SendLiveRosterMessage("R", playerName)
                self:QueueStateBroadcast()
            end
        end
    end
end

function CrossGambling:CheckRealm(playerName)
    if self:IsForeverClient() then
        return 1
    end
    local realmRelationship = UnitRealmRelationship(playerName)
    return (realmRelationship == 2) and 0 or 1
end

function CrossGambling:CGRolls()
    local game = self.game

    if game.state == "REGISTER" then
        local mode = self:GetCurrentMode()
        local minPlayers = (mode and mode.minPlayers) or 2

        if #game.players < minPlayers then
            self:Announce(L["Game_NotEnoughPlayersThisModeNeedsAt"] .. minPlayers .. ".")
            return
        end

        game.state = "ROLL"
        if not (mode and mode.usesChatPick) then
            self:UnRegisterChatEvents()
        end
        if not game.botTest then
            self:RegisterEvent("CHAT_MSG_SYSTEM", "handleSystemMessage")
        end

        self:SendMsg("Disable_Join")
        if CGCall["Disable_Join"] then
            CGCall["Disable_Join"]()
        end

        self:DispatchModeHook("OnStartRolls")
        self:QueueStateBroadcast()

    elseif game.state == "ROLL" or game.state == "DOUBLE_OR_NOTHING_ROLL" then
        self:RemindPendingPlayers()
    end
end

function CrossGambling:GetPendingPlayerAction()
    local game = self.game
    if game.state ~= "ROLL" and game.state ~= "DOUBLE_OR_NOTHING_ROLL" then return end

    if game.state == "ROLL" then
        local handled, players, prompt, instruction = self:DispatchModeHook("GetPendingPlayerAction")
        if handled then return players, prompt, instruction end
    end

    local turn = self:GetCurrentTurn()
    local mode = self:GetCurrentMode()
    local players
    if turn or (mode and mode.hostRolls) then
        players = { turn or game.hostName }
    else
        local round = game.elimination or game.hotpotato
        players = self:CheckRolls(round and round.pending)
    end

    local minRoll, maxRoll = self:GetRollRange()
    local command = minRoll == 1 and format("/roll %d", maxRoll) or format("/roll %d-%d", minRoll, maxRoll)
    return players, format(L["Game_RollRange"], minRoll, maxRoll), format(L["Game_TypeRollCommand"], command)
end

function CrossGambling:RemindPendingPlayers()
    if not self.game.host then return end

    local players, _, instruction = self:GetPendingPlayerAction()
    if players and #players > 0 then
        self:Announce(format(L["Game_RemindPlayers"], table.concat(players, ", "), instruction))
    end
end

function CrossGambling:GetRollRange()
    local doubleOrNothing = self.game and self.game.doubleOrNothing
    if self.game and self.game.state == "DOUBLE_OR_NOTHING_ROLL" and doubleOrNothing then
        return 1, doubleOrNothing.max
    end

    local handled, minRoll, maxRoll = self:DispatchModeHook("GetRollRange")
    if handled and minRoll and maxRoll then
        return minRoll, maxRoll
    end
    return 1, self:GetWagerRollCeiling()
end

function CrossGambling:rollMe()
    local minRoll, maxRoll = self:GetRollRange()
    RandomRoll(minRoll, maxRoll)
end

function CrossGambling:GetCurrentTurn()
    local doubleOrNothing = self.game and self.game.doubleOrNothing
    if self.game and self.game.state == "DOUBLE_OR_NOTHING_ROLL" and doubleOrNothing then
        return doubleOrNothing.turn
    end

    local handled, turn = self:DispatchModeHook("GetCurrentTurn")
    if handled then
        return turn
    end
    return nil
end

function CrossGambling:SettleDoubleOrNothing(amount, resultLine)
    local game = self.game
    local doubleOrNothing = game and game.doubleOrNothing
    if not doubleOrNothing then
        return
    end

    doubleOrNothing.finalAmount = amount
    doubleOrNothing.resultLine = resultLine
    game.completedDoubleOrNothing = doubleOrNothing
    game.doubleOrNothing = nil
    game.state = "ROLL"

    if amount > 0 then
        local winnerAmount, houseAmount = amount, 0
        if doubleOrNothing.allowHouseCut then
            winnerAmount, houseAmount = self:ApplyHouseCut(amount)
        end
        local debtLine = self:SettleDebt(doubleOrNothing.loser, doubleOrNothing.winner, amount, doubleOrNothing.mode, winnerAmount)
        if houseAmount > 0 then
            debtLine = debtLine .. L["Game_Plus"] .. self:MoneyText(houseAmount) .. self:CurrencyText("Game_GToTheGuild")
        end
        if doubleOrNothing.started then
            self:AddAuditEntry({
                timestamp = time(),
                action = "doubleOrNothing",
                loser = doubleOrNothing.loser,
                winner = doubleOrNothing.winner,
                originalAmount = doubleOrNothing.amount,
                finalAmount = amount,
                outcome = doubleOrNothing.outcome or "cancelled",
                rolledOne = doubleOrNothing.rolledOne,
                mode = doubleOrNothing.mode,
            })
        end
        self:FinishGame({ resultLine .. " " .. debtLine })
    else
        if doubleOrNothing.started then
            self:AddAuditEntry({
                timestamp = time(),
                action = "doubleOrNothing",
                loser = doubleOrNothing.loser,
                winner = doubleOrNothing.winner,
                originalAmount = doubleOrNothing.amount,
                finalAmount = 0,
                outcome = doubleOrNothing.outcome or "cleared",
                rolledOne = doubleOrNothing.rolledOne,
                mode = doubleOrNothing.mode,
            })
        end
        self:FinishGame({ resultLine .. L["Game_NothingIsOwed"] })
    end
end

function CrossGambling:DeclineDoubleOrNothing(reason)
    local doubleOrNothing = self.game and self.game.doubleOrNothing
    if not doubleOrNothing or self.game.state ~= "DOUBLE_OR_NOTHING_OFFER" then
        return
    end

    self:SettleDoubleOrNothing(doubleOrNothing.amount, reason or L["Game_DoubleOrNothingDeclined"])
end

function CrossGambling:SyncDoubleOrNothingRoll()
    local doubleOrNothing = self.game and self.game.doubleOrNothing
    if not doubleOrNothing or not self.game.host then
        return
    end

    self:SendMsg("DOUBLE_OR_NOTHING_ROLL", table.concat({
        doubleOrNothing.loser,
        doubleOrNothing.winner,
        doubleOrNothing.turn,
        tostring(doubleOrNothing.max),
    }, "|"))
    self:QueueStateBroadcast()
end

function CrossGambling:StartDoubleOrNothingRoll()
    local doubleOrNothing = self.game and self.game.doubleOrNothing
    if not doubleOrNothing then
        return
    end

    self.game.state = "DOUBLE_OR_NOTHING_ROLL"
    doubleOrNothing.started = true
    doubleOrNothing.turn = doubleOrNothing.loser
    doubleOrNothing.max = doubleOrNothing.amount / self:GetWagerUnit()
    self:UnRegisterChatEvents()
    self:SyncDoubleOrNothingRoll()
    self:QueueGameBoardRefresh()
    self:Announce(string.format(L["Game_DoubleOrNothingStartsTypeRoll"], doubleOrNothing.turn, doubleOrNothing.max))
end

function CrossGambling:HandleDoubleOrNothingChat(playerName, text)
    local doubleOrNothing = self.game and self.game.doubleOrNothing
    if not doubleOrNothing or self.game.state ~= "DOUBLE_OR_NOTHING_OFFER" then
        return
    end

    local normalizedName = self:NormalizePlayerName(playerName)
    local loserKey = self:NormalizePlayerName(doubleOrNothing.loser)
    local winnerKey = self:NormalizePlayerName(doubleOrNothing.winner)
    if normalizedName ~= loserKey and normalizedName ~= winnerKey then
        return
    end

    local response = self:TrimInput(text):lower()
    if response == "pass" then
        self:DeclineDoubleOrNothing(playerName .. L["Game_Passed"])
        return
    end
    if response ~= "1" or doubleOrNothing.accepted[normalizedName] then
        return
    end

    doubleOrNothing.accepted[normalizedName] = true
    self:QueueGameBoardRefresh()
    self:QueueStateBroadcast()
    if doubleOrNothing.accepted[loserKey] and doubleOrNothing.accepted[winnerKey] then
        self:StartDoubleOrNothingRoll()
    else
        local waitingFor = normalizedName == loserKey and doubleOrNothing.winner or doubleOrNothing.loser
        self:Announce(playerName .. L["Game_AcceptedDoubleOrNothingWaitingFor"] .. waitingFor .. ".")
    end
end

function CrossGambling:HandleDoubleOrNothingRoll(playerName, actualRoll, minRoll, maxRoll)
    local doubleOrNothing = self.game and self.game.doubleOrNothing
    if not doubleOrNothing or self.game.state ~= "DOUBLE_OR_NOTHING_ROLL" then
        return
    end

    if playerName ~= doubleOrNothing.turn then
        if playerName == doubleOrNothing.loser or playerName == doubleOrNothing.winner then
            self:Announce(string.format(L["Game_ItSNotYourTurnItS"], playerName, doubleOrNothing.turn))
        end
        return
    end

    if minRoll ~= 1 or maxRoll ~= doubleOrNothing.max then
        self:Announce(L["Game_RollDoesNotMatchTheExpectedRange"] .. doubleOrNothing.max .. ").")
        return
    end

    self:RecordRoll(playerName, actualRoll)
    if actualRoll == 1 then
        doubleOrNothing.rolledOne = playerName
        if playerName == doubleOrNothing.loser then
            doubleOrNothing.outcome = "doubled"
            self:SettleDoubleOrNothing(doubleOrNothing.amount * 2, playerName .. L["Game_RolledA1TheDebtIsDoubled"])
        else
            doubleOrNothing.outcome = "cleared"
            self:SettleDoubleOrNothing(0, playerName .. L["Game_RolledA1TheDebtIsCleared"])
        end
        return
    end

    doubleOrNothing.max = actualRoll
    doubleOrNothing.turn = playerName == doubleOrNothing.loser and doubleOrNothing.winner or doubleOrNothing.loser
    self:SyncDoubleOrNothingRoll()
    self:Announce(string.format(L["Game_ItSYourTurnTypeRoll"], doubleOrNothing.turn, doubleOrNothing.max))
end

function CrossGambling:BeginDoubleOrNothing(loserName, winnerName, amount, modeName, allowHouseCut)
    local game = self.game
    amount = tonumber(amount)
    if not game or not game.host or not game.doubleOrNothingEnabled or not amount or amount / self:GetWagerUnit() < 2 then
        return false
    end

    local doubleOrNothing = {
        loser = loserName,
        winner = winnerName,
        amount = amount,
        mode = modeName,
        allowHouseCut = allowHouseCut == true,
        accepted = {},
    }
    game.doubleOrNothing = doubleOrNothing
    game.state = "DOUBLE_OR_NOTHING_OFFER"
    self:RegisterChatEvents()
    self:SendMsg("DOUBLE_OR_NOTHING_OFFER", table.concat({ loserName, winnerName, tostring(amount) }, "|"))
    self:QueueGameBoardRefresh()
    self:QueueStateBroadcast()
    self:Announce(string.format(self:CurrencyText("Game_OwesGAndType1Within30"), loserName, winnerName, self:MoneyText(amount), loserName, winnerName))

    C_Timer.After(30, function()
        if self.game and self.game.doubleOrNothing == doubleOrNothing and self.game.state == "DOUBLE_OR_NOTHING_OFFER" then
            self:DeclineDoubleOrNothing(L["Game_DoubleOrNothingTimedOut"])
        end
    end)
    return true
end


function CrossGambling:SettleDebt(loserName, winnerName, amount, modeName, winnerAmount)
    winnerAmount = winnerAmount or amount
    local ledgerId = self:RecordLedgerDebt(loserName, winnerName, amount, winnerAmount, modeName)
    if amount > 0 then
        self.game.result = self.game.result or {}
        table.insert(self.game.result, {
            loser = loserName,
            winner = winnerName,
            winnerAmount = winnerAmount,
            guildAmount = amount - winnerAmount,
            ledgerId = ledgerId,
        })
    end
    self:TrackPlayerCardDebt(loserName, winnerName, amount, winnerAmount)
    self:updatePlayerStat(loserName, -amount, modeName)
    self:updatePlayerStat(winnerName, winnerAmount, modeName)

    self:AddAuditEntry({
        timestamp = time(),
        action    = "debt",
        loser     = loserName,
        winner    = winnerName,
        amount    = amount,
        winnerAmount = winnerAmount,
        guildAmount = amount - winnerAmount,
        ledgerId = ledgerId,
        mode = modeName,
    })

    return string.format(self:CurrencyText("Game_OwesG"), loserName, winnerName, self:MoneyText(winnerAmount))
end

function CrossGambling:ApplyHouseCut(amount)
    if not self.game.house then
        return amount, 0
    end

    local houseAmount = math.floor(amount * self:GetHouseCut() / 100)
    if houseAmount > 0 and not self:IsBotTest() then
        self:updatePlayerStat("guild", houseAmount)
        self.db.global.housestats = (self.db.global.housestats or 0) + houseAmount
        local _, profile = self:GetActiveStatProfile()
        profile.housestats = (profile.housestats or 0) + houseAmount
        profile.updatedAt = time()
    end

    return amount - houseAmount, houseAmount
end

function CrossGambling:FinishGame(lines)
    self:CommitPlayerCardGame()
    for _, line in ipairs(lines or {}) do
        self:Announce(line)
    end
    self:CloseGame()
end

function CrossGambling:CloseGame()
    if self.game.doubleOrNothing then
        self:SettleDoubleOrNothing(self.game.doubleOrNothing.amount, L["Game_DoubleOrNothingEnded"])
        return
    end

    if self.game.host then
        self.game.result = self.game.result or {}
    end
    self:CaptureCompletedGameBoard()
    if self.game.host then
        self:SendStateSnapshot("ALERT")
    end
    self:DispatchModeHook("OnEnd")

    if self.game.host then
        self:SendMsg("GAME_OVER")
    end

    self:ResetGameState()
    self:RefreshWagerControls()

    if CGCall["GAME_OVER"] then
        CGCall["GAME_OVER"]()
    end
end

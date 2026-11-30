local _, ns = ...
local L = ns.L
local CrossGambling = ns.CG

function CrossGambling:IsBotTest()
    return self.game and self.game.botTest == true
end


function CrossGambling:TrimInput(text)
    if not text then
        return ""
    end

    return (tostring(text):gsub("^%s+", ""):gsub("%s+$", ""))
end

function CrossGambling:IsForeverClient()
    if type(RegionalUniqueNamesEnabled) == "function" and RegionalUniqueNamesEnabled() then
        return true
    end
    local interfaceVersion = select(4, GetBuildInfo())
    return type(interfaceVersion) == "number"
        and interfaceVersion >= 16000
        and interfaceVersion < 20000
end

function CrossGambling:CurrencyText(key)
    return L[self:IsForeverClient() and (key .. "_Coins") or key]
end

function CrossGambling:StatMoney(amount)
    return self:IsForeverClient() and self:FormatMoney(amount) or amount
end

function CrossGambling:MoneyText(amount)
    if self:IsForeverClient() then return self:FormatMoney(amount) end
    return self:addCommas(amount)
end

function CrossGambling:FormatMoney(amount)
    amount = tonumber(amount) or 0
    if not self:IsForeverClient() then
        return self:addCommas(amount) .. L["Common_GoldSuffix"]
    end

    local value = math.abs(amount)
    local parts = {}
    local gold = math.floor(value / 10000)
    local silver = math.floor(value / 100) % 100
    local copper = value % 100
    if gold > 0 then
        parts[#parts + 1] = self:addCommas(gold) .. L["Common_GoldSuffix"]
    end
    if silver > 0 then parts[#parts + 1] = silver .. L["Currency_SilverSuffix"] end
    if copper > 0 or #parts == 0 then parts[#parts + 1] = copper .. L["Currency_CopperSuffix"] end
    return (amount < 0 and "-" or "") .. table.concat(parts, " ")
end

function CrossGambling:ParseMoney(value, requireSuffix)
    if type(value) == "number" or not self:IsForeverClient() then
        return tonumber(value)
    end

    local input = self:TrimInput(value):lower()
    local sign = 1
    if input:sub(1, 1) == "-" then
        sign = -1
        input = input:sub(2)
    elseif input:sub(1, 1) == "+" then
        input = input:sub(2)
    end
    if not requireSuffix and input:match("^%d+$") then return sign * tonumber(input) * 10000 end

    local amount, previousUnit = 0, math.huge
    local factors = { g = 10000, s = 100, c = 1 }
    while input ~= "" do
        local digits, suffix, rest = input:match("^(%d+)%s*([gsc])%s*(.*)$")
        local factor = factors[suffix]
        if not factor or factor >= previousUnit then return nil end
        amount = amount + tonumber(digits) * factor
        previousUnit, input = factor, rest
    end
    return previousUnit < math.huge and sign * amount or nil
end

function CrossGambling:GetSurnameSeparator()
    local separators = Constants and Constants.CharacterNameSeparatorConsts
    return separators and separators.CHARACTERNAME_SURNAME_SEPARATOR or " "
end

function CrossGambling:GetUnitPlayerName(unit)
    local name, surname = (UnitNameUnmodified or UnitName)(unit or "player")
    if issecretvalue and (issecretvalue(name) or issecretvalue(surname)) then
        return nil
    end
    if type(name) ~= "string" or name == "" then
        return nil
    end
    if self:IsForeverClient() and type(surname) == "string" and surname ~= "" then
        local suffix = self:GetSurnameSeparator() .. surname
        if name:sub(-#suffix) ~= suffix then
            name = name .. suffix
        end
    end
    return name
end

function CrossGambling:ParsePlayerNameArguments(args, count)
    args = self:TrimInput(args)
    if count == 1 then
        if args:sub(1, 1) == '"' then
            args = args:match('^"([^"]+)"$')
        end
        args = args and self:TrimInput(args)
        return args and args ~= "" and args or nil
    end
    local names = {}
    local position = 1
    local quoted = false
    while position <= #args do
        local startAt = args:find("%S", position)
        if not startAt then break end
        if args:sub(startAt, startAt) == '"' then
            local endAt = args:find('"', startAt + 1, true)
            if not endAt or (endAt < #args and not args:sub(endAt + 1, endAt + 1):match("%s")) then
                return nil
            end
            local name = self:TrimInput(args:sub(startAt + 1, endAt - 1))
            if name == "" then return nil end
            names[#names + 1] = name
            position = endAt + 1
            quoted = true
        else
            local endAt = args:find("%s", startAt) or (#args + 1)
            names[#names + 1] = args:sub(startAt, endAt - 1)
            position = endAt
        end
    end
    if not quoted and self:IsForeverClient() and #names == count * 2 then
        local fullNames = {}
        for index = 1, count do
            fullNames[index] = names[index * 2 - 1] .. self:GetSurnameSeparator() .. names[index * 2]
        end
        names = fullNames
    end
    if #names ~= count then return nil end
    return unpack(names)
end

function CrossGambling:GetForeverRuleset()
    if not self:IsForeverClient() then
        return nil
    end

    local rules = Enum and Enum.GameRule
    if not (rules and C_GameRules and C_GameRules.IsGameRuleActive) then
        return "PvE"
    end

    local function isActive(rule)
        return rule ~= nil and C_GameRules.IsGameRuleActive(rule)
    end

    if isActive(rules.HardcoreRuleset) then
        return "Hardcore"
    elseif isActive(rules.RPRuleset) then
        return "RP"
    elseif isActive(rules.PvPRuleset) then
        return "PvP"
    end

    return "PvE"
end

function CrossGambling:ShortPlayerName(name)
    if not name then
        return nil
    end

    name = self:TrimInput(name)
    if self:IsForeverClient() then
        return name
    end
    return (strsplit("-", name, 2))
end

function CrossGambling:NormalizePlayerName(name, preserveRealm)
    if not name then
        return nil
    end

    name = strtrim(tostring(name))
    if name == "" then
        return nil
    end

    if not preserveRealm then
        name = self:ShortPlayerName(name)
        if not name or name == "" then
            return nil
        end
    end

    return strlower(name)
end

function CrossGambling:ClampInteger(value, low, high)
    local numericValue = tonumber(value)
    if not numericValue then
        return nil
    end

    numericValue = math.floor(numericValue)
    if numericValue < low then
        numericValue = low
    elseif numericValue > high then
        numericValue = high
    end

    return numericValue
end

function CrossGambling:addCommas(value)
    local text = tostring(value)
    local sign, digits = text:match("^(-?)(%d+)$")
    if not digits or #digits <= 3 then
        return text
    end

    local formatted = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    formatted = formatted:gsub("^,", "")
    return sign .. formatted
end

function CrossGambling:String(players)
    local names = {}
    for i = 1, #players do
        local entry = players[i]
        names[i] = type(entry) == "table" and entry.name or tostring(entry)
    end

    if #names == 0 then
        return ""
    elseif #names == 1 then
        return names[1]
    end

    return table.concat(names, ", ", 1, #names - 1) .. L["Common_And"] .. names[#names]
end

function CrossGambling:CountKeys(tbl)
    local count = 0
    for _ in pairs(tbl or {}) do
        count = count + 1
    end
    return count
end

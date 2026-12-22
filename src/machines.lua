-- The two machines, as data: what they cost, what they pay and how they differ.
-- Pure Lua. The sources for the figures are in docs/superpowers/specs.
--
-- Money is always a whole number: marks in KULTAPOKERI, cents in JOKERIPOKERI.
-- A bet is a step from 1 to 5; stakes[bet] is what it costs.

local poker = require("src.poker")

local Machines = { DEFAULT = "jokeri" }

-- winOf(handId, bet) gives a win, or false when the hand cannot be made.
local function buildPaytable(winOf)
    local paytable = {}
    for i, hand in ipairs(poker.HANDS) do
        local pays = {}
        for bet = 1, 5 do pays[bet] = winOf(hand.id, bet) end
        paytable[i] = { id = hand.id, name = hand.name, pays = pays }
    end
    return paytable
end

-- Without the joker (bets 1 and 2) there is no five of a kind. The 2 mk wins
-- for three of a kind and two pairs (6 mk) are a guess.
local KULTA_WINS = {
    five_kind = { false, false, 60, 80, 100 },
    straight_flush = { 20, 40, 60, 80, 100 },
    four_kind = { 15, 30, 45, 60, 75 },
    full_house = { 10, 20, 30, 40, 50 },
    flush = { 5, 10, 15, 20, 25 },
    straight = { 4, 8, 12, 16, 20 },
    three_kind = { 3, 6, 6, 8, 10 },
    two_pair = { 3, 6, 6, 8, 10 },
}

Machines.kulta = {
    id = "kulta",
    title = "KULTAPOKERI",
    unit = "MK",
    decimals = false,
    stakes = { 1, 2, 3, 4, 5 },
    startBet = 3,
    startMoney = 20,
    coins = { small = 1, big = 5 },
    mainPrize = 100,
    paytable = buildPaytable(function(handId, bet) return KULTA_WINS[handId][bet] end),
    jokers = { 0, 0, 1, 1, 1 },   -- in the deck, for each bet
    doubleMax = 50,               -- a bigger win is collected at once
    jokerInDouble = false,
    redSevenKeeps = false,
    countStep = 1,                -- how a win counts up on the screen
    payoutCoin = 5,
    saveFile = "money.txt",
    oldSaveFile = "credits.txt",  -- from version 1 of the game
}

local JOKERI_STAKES = { 20, 40, 60, 80, 100 }
local JOKERI_MULTIPLES = {
    five_kind = 50, straight_flush = 30, four_kind = 15, full_house = 8,
    flush = 4, straight = 3, three_kind = 2, two_pair = 2,
}

Machines.jokeri = {
    id = "jokeri",
    title = "JOKERIPOKERI",
    unit = "€",
    decimals = true,
    stakes = JOKERI_STAKES,
    startBet = 3,
    startMoney = 1000,
    coins = { small = 100, big = 200 },
    mainPrize = 5000,
    paytable = buildPaytable(function(handId, bet) return JOKERI_MULTIPLES[handId] * JOKERI_STAKES[bet] end),
    multiples = JOKERI_MULTIPLES,
    jokers = { 1, 1, 1, 1, 1 },
    -- These hands at the top bet add a joker to the deck of the next round.
    extraJokerHands = { five_kind = true, straight_flush = true, four_kind = true, full_house = true },
    doubleMax = 2500,
    jokerInDouble = true,
    redSevenKeeps = true,
    countStep = 20,
    payoutCoin = 100,
    saveFile = "money-jokeri.txt",
}

-- What a hand pays at a bet from 1 to 5. handId is nil for a losing hand.
function Machines.payout(machine, handId, bet)
    for _, entry in ipairs(machine.paytable) do
        if entry.id == handId then return entry.pays[bet] or 0 end
    end
    return 0
end

-- Money as the screen shows it, without the unit: "12" or "0,20".
function Machines.amount(machine, value)
    if not machine.decimals then return tostring(value) end
    return string.format("%d,%02d", math.floor(value / 100), value % 100)
end

-- A round sum, with the unit and without decimals: "5 MK" or "2 €".
function Machines.roundSum(machine, value)
    return (machine.decimals and value / 100 or value) .. " " .. machine.unit
end

return Machines

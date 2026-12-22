-- Card rules that every machine shares: the deck, what a hand is worth with
-- jokers in it, and the double-up guess. What a hand pays is in src/machines.lua.
-- Pure Lua, no LÖVE dependency, so it can be tested with plain LuaJIT.
--
-- A card is { rank = 2..14, suit = "h"|"d"|"c"|"s" } (ace = 14) or { joker = true }.

local M = {}

M.SUITS = { "h", "d", "c", "s" }

-- Best hand first. Five of a kind needs a joker.
M.HANDS = {
    { id = "five_kind", name = "VIITOSET" },
    { id = "straight_flush", name = "VÄRISUORA" },
    { id = "four_kind", name = "NELOSET" },
    { id = "full_house", name = "TÄYSKÄSI" },
    { id = "flush", name = "VÄRI" },
    { id = "straight", name = "SUORA" },
    { id = "three_kind", name = "KOLMOSET" },
    { id = "two_pair", name = "KAKSI PARIA" },
}

function M.newDeck(jokers)
    local deck = {}
    for _, suit in ipairs(M.SUITS) do
        for rank = 2, 14 do
            table.insert(deck, { rank = rank, suit = suit })
        end
    end
    for _ = 1, jokers do
        table.insert(deck, { joker = true })
    end
    return deck
end

-- Fisher-Yates. randomInt(n) must return an integer in 1..n.
function M.shuffle(deck, randomInt)
    randomInt = randomInt or math.random
    for i = #deck, 2, -1 do
        local j = randomInt(i)
        deck[i], deck[j] = deck[j], deck[i]
    end
    return deck
end

-- True when the ranks could be five in a row once jokers fill the gaps. The
-- ranks must all be different. An ace is the highest or the lowest card.
local function fitsStraight(cards)
    local function fits(aceRank)
        local low, high = 14, 1
        for _, card in ipairs(cards) do
            local rank = card.rank == 14 and aceRank or card.rank
            low, high = math.min(low, rank), math.max(high, rank)
        end
        return high - low <= 4
    end
    return fits(14) or fits(1)
end

-- Returns the paying hand id for five cards, or nil when the hand does not pay.
-- Jokers count as whatever card makes the best hand.
function M.evaluate(hand)
    local naturals, countByRank = {}, {}
    local jokers, ranks, pairCount, most, oneSuit = 0, 0, 0, 0, true
    for _, card in ipairs(hand) do
        if card.joker then
            jokers = jokers + 1
        else
            table.insert(naturals, card)
            local count = (countByRank[card.rank] or 0) + 1
            countByRank[card.rank] = count
            if count == 1 then ranks = ranks + 1 elseif count == 2 then pairCount = pairCount + 1 end
            most = math.max(most, count)
            oneSuit = oneSuit and card.suit == naturals[1].suit
        end
    end

    local same = most + jokers   -- the largest set of one rank
    local straight = ranks == #naturals and fitsStraight(naturals)

    if same >= 5 then return "five_kind" end
    if straight and oneSuit then return "straight_flush" end
    if same == 4 then return "four_kind" end
    if ranks == 2 then return "full_house" end
    if oneSuit then return "flush" end
    if straight then return "straight" end
    if same == 3 then return "three_kind" end
    if pairCount == 2 then return "two_pair" end
    return nil
end

local function cardKey(card)
    return card.joker and "joker" or (card.rank .. card.suit)
end

-- True when the fifth card can still change what the hand pays, so turning it
-- over is worth some suspense. jokers is how many the whole deck has.
function M.lastCardMatters(fourCards, jokers)
    local inHand = {}
    for _, card in ipairs(fourCards) do
        inHand[cardKey(card)] = (inHand[cardKey(card)] or 0) + 1
    end
    local hand = { fourCards[1], fourCards[2], fourCards[3], fourCards[4] }
    local first, seenOne = nil, false
    for _, card in ipairs(M.newDeck(jokers)) do
        local key = cardKey(card)
        if (inHand[key] or 0) > 0 then
            inHand[key] = inHand[key] - 1
        else
            hand[5] = card
            local result = M.evaluate(hand)
            if seenOne and result ~= first then return true end
            first, seenOne = result, true
        end
    end
    return false
end

-- Double-up ("tuplaus"): small is 1-6 (ace counts as 1), big is 8-13. A joker
-- wins whichever way you guessed. A seven loses, but on some machines a red
-- seven lets you keep the win. Returns "win", "keep" or "lose".
function M.doubleUp(card, choice, redSevenKeeps)
    if card.joker then return "win" end
    local value = card.rank == 14 and 1 or card.rank
    if value == 7 then
        local red = card.suit == "h" or card.suit == "d"
        return red and redSevenKeeps and "keep" or "lose"
    end
    return (value < 7) == (choice == "small") and "win" or "lose"
end

return M

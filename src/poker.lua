-- Poker rules: deck, hand evaluation with one wild joker, payouts and double-up.
-- Pure Lua, no LÖVE dependency, so it can be tested with plain LuaJIT.
--
-- A card is { rank = 2..14, suit = "h"|"d"|"c"|"s" } (ace = 14) or { joker = true }.

local M = {}

M.SUITS = { "h", "d", "c", "s" }

-- The joker is in the deck only from this bet up.
M.JOKER_MIN_BET = 3
M.MAX_BET = 5

-- Best hand first. pays[bet] is the win in marks for bets 1-5; false means the
-- hand cannot be made at that bet, because five of a kind needs the joker.
-- Sources are in docs/superpowers/specs. The 2 mk wins for three of a kind and
-- two pairs (6 mk) are a guess.
M.PAYTABLE = {
    { id = "five_kind",      name = "VIITOSET",    pays = { false, false, 60, 80, 100 } },
    { id = "straight_flush", name = "VÄRISUORA",   pays = { 20, 40, 60, 80, 100 } },
    { id = "four_kind",      name = "NELOSET",     pays = { 15, 30, 45, 60, 75 } },
    { id = "full_house",     name = "TÄYSKÄSI",    pays = { 10, 20, 30, 40, 50 } },
    { id = "flush",          name = "VÄRI",        pays = { 5, 10, 15, 20, 25 } },
    { id = "straight",       name = "SUORA",       pays = { 4, 8, 12, 16, 20 } },
    { id = "three_kind",     name = "KOLMOSET",    pays = { 3, 6, 6, 8, 10 } },
    { id = "two_pair",       name = "KAKSI PARIA", pays = { 3, 6, 6, 8, 10 } },
}

local byId = {}
for index, entry in ipairs(M.PAYTABLE) do
    byId[entry.id] = { entry = entry, strength = #M.PAYTABLE - index + 1 }
end

function M.entry(handId)
    return byId[handId] and byId[handId].entry
end

local function strength(handId)
    return handId and byId[handId].strength or 0
end

function M.newDeck(withJoker)
    local deck = {}
    for _, suit in ipairs(M.SUITS) do
        for rank = 2, 14 do
            table.insert(deck, { rank = rank, suit = suit })
        end
    end
    if withJoker then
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

local function isStraight(ranks)
    -- ranks: 5 distinct ranks sorted ascending
    if ranks[5] - ranks[1] == 4 then
        return true
    end
    -- Ace plays low: A-2-3-4-5
    return ranks[1] == 2 and ranks[2] == 3 and ranks[3] == 4 and ranks[4] == 5 and ranks[5] == 14
end

-- Evaluates five cards with no joker. Duplicates are allowed, because a joker
-- standing in for a card already in the hand makes the same-rank sets it could
-- make as another suit.
local function evaluateNatural(cards)
    local countByRank, flush = {}, true
    for _, card in ipairs(cards) do
        countByRank[card.rank] = (countByRank[card.rank] or 0) + 1
        if card.suit ~= cards[1].suit then
            flush = false
        end
    end

    local counts, ranks = {}, {}
    for rank, count in pairs(countByRank) do
        table.insert(counts, count)
        table.insert(ranks, rank)
    end
    table.sort(counts, function(a, b) return a > b end)
    table.sort(ranks)

    local straight = #ranks == 5 and isStraight(ranks)

    if counts[1] == 5 then return "five_kind" end
    if straight and flush then return "straight_flush" end
    if counts[1] == 4 then return "four_kind" end
    if counts[1] == 3 and counts[2] == 2 then return "full_house" end
    if flush then return "flush" end
    if straight then return "straight" end
    if counts[1] == 3 then return "three_kind" end
    if counts[1] == 2 and counts[2] == 2 then return "two_pair" end
    return nil
end

-- Returns the paying hand id for five cards, or nil when the hand does not pay.
function M.evaluate(hand)
    local naturals, hasJoker = {}, false
    for _, card in ipairs(hand) do
        if card.joker then
            hasJoker = true
        else
            table.insert(naturals, card)
        end
    end
    if not hasJoker then
        return evaluateNatural(naturals)
    end

    -- Try the joker as every card and keep the best result.
    local best = nil
    local candidate = { naturals[1], naturals[2], naturals[3], naturals[4] }
    for _, suit in ipairs(M.SUITS) do
        for rank = 2, 14 do
            candidate[5] = { rank = rank, suit = suit }
            local result = evaluateNatural(candidate)
            if strength(result) > strength(best) then
                best = result
            end
        end
    end
    return best
end

-- True when the fifth card can still change what the hand pays, so turning it
-- over is worth some suspense.
function M.lastCardMatters(fourCards, withJoker)
    local inHand = {}
    for _, card in ipairs(fourCards) do
        inHand[card.joker and "joker" or (card.rank .. card.suit)] = true
    end
    local hand = { fourCards[1], fourCards[2], fourCards[3], fourCards[4] }
    local first, seenOne = nil, false
    for _, card in ipairs(M.newDeck(withJoker)) do
        if not inHand[card.joker and "joker" or (card.rank .. card.suit)] then
            hand[5] = card
            local result = M.evaluate(hand)
            if seenOne and result ~= first then return true end
            first, seenOne = result, true
        end
    end
    return false
end

-- Marks won for a hand at the given bet (1-5).
function M.payout(handId, bet)
    local entry = M.entry(handId)
    return entry and entry.pays[bet] or 0
end

-- Double-up ("tuplaus"): small is 1-6 (ace counts as 1), big is 8-13.
-- A seven loses whichever way you guessed.
function M.doubleUpWins(card, choice)
    local value = card.rank == 14 and 1 or card.rank
    if value == 7 then
        return false
    end
    if choice == "small" then
        return value <= 6
    end
    return value >= 8
end

return M

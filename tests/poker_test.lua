local T = require("tests.lib")
local poker = require("src.poker")
local test, eq, hand = T.test, T.eq, T.hand

local function evaluates(text, expected)
    test(text .. " -> " .. tostring(expected), function()
        eq(poker.evaluate(hand(text)), expected)
    end)
end

-- Natural hands
evaluates("9h 10h Jh Qh Kh", "straight_flush")
evaluates("10s Js Qs Ks As", "straight_flush")
evaluates("As 2s 3s 4s 5s", "straight_flush")
evaluates("7c 7d 7h 7s 2c", "four_kind")
evaluates("Kc Kd Ks 3h 3d", "full_house")
evaluates("2h 5h 9h Jh Kh", "flush")
evaluates("5c 6d 7h 8s 9c", "straight")
evaluates("Ac 2d 3h 4s 5c", "straight")
evaluates("10c Jd Qh Ks Ac", "straight")
evaluates("8c 8d 8h Ks 2c", "three_kind")
evaluates("Jc Jd 4h 4s 9c", "two_pair")

-- Losing hands: one pair or less, and no wrap-around straights
evaluates("Jc Jd 4h 5s 9c", nil)
evaluates("2c 5d 9h Ks 7c", nil)
evaluates("Qc Kd Ah 2s 3c", nil)

-- Joker is wild
evaluates("As Ah Ad Ac JO", "five_kind")
evaluates("9h 10h JO Qh Kh", "straight_flush")
evaluates("6h 7h 8h 9h JO", "straight_flush")
evaluates("7c 7d 7h JO 2c", "four_kind")
evaluates("Kc Kd 3s 3h JO", "full_house")
evaluates("2h 5h 9h Jh JO", "flush")
evaluates("5c 6d JO 8s 9c", "straight")
evaluates("8c 8d JO Ks 2c", "three_kind")
evaluates("2c 5d 9h Ks JO", nil)

test("deck with joker has 52 unique cards and one joker", function()
    local deck = poker.newDeck(true)
    eq(#deck, 53, "size")
    local seen, jokers = {}, 0
    for _, card in ipairs(deck) do
        if card.joker then
            jokers = jokers + 1
        else
            local key = card.rank .. card.suit
            T.truthy(not seen[key], "unique " .. key)
            seen[key] = true
        end
    end
    eq(jokers, 1, "jokers")
end)

test("deck without joker has 52 cards", function()
    eq(#poker.newDeck(false), 52)
end)

test("shuffle keeps every card", function()
    local deck = poker.newDeck(true)
    local calls = 0
    poker.shuffle(deck, function(n) calls = calls + 1; return ((calls * 7) % n) + 1 end)
    eq(#deck, 53, "size")
    local seen = {}
    for _, card in ipairs(deck) do
        seen[card.joker and "JO" or (card.rank .. card.suit)] = true
    end
    local count = 0
    for _ in pairs(seen) do count = count + 1 end
    eq(count, 53, "distinct cards")
end)

test("payouts match the original pay table", function()
    eq(poker.payout("two_pair", 1), 3)
    eq(poker.payout("straight_flush", 1), 20)
    eq(poker.payout("three_kind", 3), 6)
    eq(poker.payout("flush", 3), 15)
    eq(poker.payout("five_kind", 3), 60)
    eq(poker.payout("four_kind", 5), 75)
    eq(poker.payout("five_kind", 5), 100)
    eq(poker.payout(nil, 5), 0)
end)

test("five of a kind has no payout at bets without the joker", function()
    eq(poker.payout("five_kind", 1), 0)
    eq(poker.payout("five_kind", 2), 0)
end)

test("no hand pays less at a higher bet, or more than a better hand", function()
    for index, entry in ipairs(poker.PAYTABLE) do
        eq(#entry.pays, poker.MAX_BET, entry.id .. " bets")
        for bet = 1, poker.MAX_BET do
            local pays = poker.payout(entry.id, bet)
            T.truthy(bet == 1 or pays >= poker.payout(entry.id, bet - 1), entry.id .. " grows with the bet")
            local better = poker.PAYTABLE[index - 1]
            T.truthy(not better or not better.pays[bet] or better.pays[bet] >= pays, entry.id .. " order")
        end
    end
end)

local function matters(text, withJoker, expected)
    test("last card after " .. text .. " matters: " .. tostring(expected), function()
        eq(poker.lastCardMatters(hand(text), withJoker), expected)
    end)
end
matters("10h 2c Jd 10s", false, true)    -- a pair can become two pairs
matters("2h 5h 9h Kh", false, true)      -- flush draw
matters("2h 5c 9d Ks", false, false)     -- can only pair up
matters("2h 5c 9d Ks", true, false)      -- the joker only makes a pair
matters("Ah Ad Kc Ks", false, true)      -- two pairs can become a full house

test("paytable is ordered from best hand to worst", function()
    eq(poker.PAYTABLE[1].id, "five_kind")
    eq(poker.PAYTABLE[#poker.PAYTABLE].id, "two_pair")
end)

-- Double-up: small is A-6 (ace counts as 1), big is 8-K, a seven always loses.
local function guess(cardText, choice, expected)
    test("double-up " .. cardText .. " " .. choice .. " -> " .. tostring(expected), function()
        eq(poker.doubleUpWins(hand(cardText)[1], choice), expected)
    end)
end
guess("Ah", "small", true)
guess("6c", "small", true)
guess("6c", "big", false)
guess("8d", "big", true)
guess("Ks", "big", true)
guess("Ks", "small", false)
guess("7h", "small", false)
guess("7h", "big", false)

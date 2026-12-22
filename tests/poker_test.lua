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

-- Two jokers
evaluates("As Ah Ad JO JO", "five_kind")
evaluates("9h JO JO Qh Kh", "straight_flush")
evaluates("Ah 2h JO JO 5h", "straight_flush")
evaluates("7c 7d JO JO 2c", "four_kind")
evaluates("2h 5h JO JO Kh", "flush")
evaluates("5c 6d JO JO 9c", "straight")
evaluates("2c 7d JO JO Ks", "three_kind")

-- The slow way to value a joker: try it as every card and keep the best hand.
local function slowEvaluate(hand)
    local strength = {}
    for index, entry in ipairs(poker.HANDS) do strength[entry.id] = #poker.HANDS - index + 1 end
    local best = nil
    for _, card in ipairs(poker.newDeck(0)) do
        local result = poker.evaluate({ hand[1], hand[2], hand[3], hand[4], card })
        if (strength[result] or 0) > (strength[best] or 0) then best = result end
    end
    return best
end

test("a joker is worth the best card it could be, in 5000 random hands", function()
    math.randomseed(7)
    for _ = 1, 5000 do
        local deck = poker.shuffle(poker.newDeck(0))
        deck[5] = { joker = true }
        local cards = { deck[1], deck[2], deck[3], deck[4], deck[5] }
        local text = ""
        for i = 1, 4 do text = text .. cards[i].rank .. cards[i].suit .. " " end
        eq(poker.evaluate(cards), slowEvaluate(cards), text .. "JO")
    end
end)

test("deck with joker has 52 unique cards and one joker", function()
    local deck = poker.newDeck(1)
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
    eq(#poker.newDeck(0), 52)
end)

test("deck with the extra joker has 54 cards, two of them jokers", function()
    local jokers = 0
    for _, card in ipairs(poker.newDeck(2)) do jokers = jokers + (card.joker and 1 or 0) end
    eq(#poker.newDeck(2), 54); eq(jokers, 2)
end)

test("shuffle keeps every card", function()
    local deck = poker.newDeck(1)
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

local function matters(text, jokers, expected)
    test("last card after " .. text .. ", " .. jokers .. " jokers, matters: " .. tostring(expected), function()
        eq(poker.lastCardMatters(hand(text), jokers), expected)
    end)
end
matters("10h 2c Jd 10s", 0, true)    -- a pair can become two pairs
matters("2h 5h 9h Kh", 0, true)      -- flush draw
matters("2h 5c 9d Ks", 0, false)     -- can only pair up
matters("2h 5c 9d Ks", 1, false)      -- the joker only makes a pair
matters("Ah Ad Kc Ks", 0, true)      -- two pairs can become a full house
matters("2h 5c 9d JO", 1, true)       -- the joker is in the hand: a pair makes three
matters("2h 5c 9d JO", 2, true)
matters("2h 5c 9d Ks", 2, false)     -- one joker of the two only makes a pair

test("hands are listed from best to worst", function()
    eq(poker.HANDS[1].id, "five_kind"); eq(poker.HANDS[1].name, "VIITOSET")
    eq(poker.HANDS[#poker.HANDS].id, "two_pair")
end)

-- Double-up: small is A-6 (ace counts as 1), big is 8-K.
local function guess(cardText, choice, expected, redSevenKeeps)
    test("double-up " .. cardText .. " " .. choice .. " -> " .. expected, function()
        eq(poker.doubleUp(hand(cardText)[1], choice, redSevenKeeps), expected)
    end)
end
guess("Ah", "small", "win")
guess("6c", "small", "win")
guess("6c", "big", "lose")
guess("8d", "big", "win")
guess("Ks", "big", "win")
guess("Ks", "small", "lose")
guess("7h", "small", "lose")
guess("7h", "big", "lose")
for _, choice in ipairs({ "small", "big" }) do
    guess("7h", choice, "keep", true)
    guess("7d", choice, "keep", true)
    guess("7s", choice, "lose", true)
    guess("7c", choice, "lose", true)
    guess("JO", choice, "win", true)
end

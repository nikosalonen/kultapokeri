-- Works out exactly what Jokeripokeri returns to a player who always holds the
-- best cards, and compares it with the known figures. It goes through every
-- possible hand, so it takes about ten seconds and is not part of tests/run.lua.
--
-- With one joker the published return is 90.1958 %. RAY has said that the extra
-- joker adds about one percentage point at the top bet.
package.path = "./?.lua;" .. package.path
local ffi = require("ffi")
local bit = require("bit")
local poker = require("src.poker")
local Machines = require("src.machines")

local machine = Machines.jokeri
local TOP_BET = #machine.stakes
local ALL = 31   -- a set of held cards is a number from 0 to 31, one bit per card

local function choose(n, k)
    local ways = 1
    for i = 1, k do ways = ways * (n - k + i) / i end
    return ways
end

-- Returns the average win as a share of the bet, and how often the player gets
-- a hand that earns the extra joker.
local function perfectPlay(jokers)
    local deck = poker.newDeck(jokers)
    local size = #deck

    -- Every set of up to five cards gets its own place in one long array.
    local place, first, places = {}, {}, 0
    for count = 0, 5 do
        first[count] = places
        places = places + choose(size, count)
        place[count] = {}
        for card = 0, size - 1 do place[count][card] = card >= count and choose(card, count) or 0 end
    end

    local cards, held = ffi.new("int[5]"), ffi.new("int[32]")
    local function placeHeldSets()
        for set = 0, ALL do
            local count, at = 0, 0
            for i = 0, 4 do
                if bit.band(set, bit.lshift(1, i)) ~= 0 then
                    count = count + 1
                    at = at + place[count][cards[i]]
                end
            end
            held[set] = first[count] + at
        end
    end
    local function forEachHand(visit)
        for a = 0, size - 5 do for b = a + 1, size - 4 do for c = b + 1, size - 3 do
            for d = c + 1, size - 2 do for e = d + 1, size - 1 do
                cards[0], cards[1], cards[2], cards[3], cards[4] = a, b, c, d, e
                visit()
            end end
        end end end
    end

    -- For every set of cards: the total of all five-card hands that contain it.
    local pay, bonus = ffi.new("double[?]", places), ffi.new("double[?]", places)
    local hand = {}
    forEachHand(function()
        for i = 0, 4 do hand[i + 1] = deck[cards[i] + 1] end
        local handId = poker.evaluate(hand)
        if not handId then return end
        local win = Machines.payout(machine, handId, TOP_BET) / machine.stakes[TOP_BET]
        local earns = machine.extraJokerHands[handId] and 1 or 0
        placeHeldSets()
        for set = 0, ALL do
            pay[held[set]] = pay[held[set]] + win
            bonus[held[set]] = bonus[held[set]] + earns
        end
    end)

    local draws = {}
    for set = 0, ALL do
        local count = 0
        for i = 0, 4 do count = count + bit.band(bit.rshift(set, i), 1) end
        draws[set] = choose(size - 5, 5 - count)
    end
    local handPay, handBonus = ffi.new("double[32]"), ffi.new("double[32]")
    local totalPay, totalBonus, hands = 0, 0, 0
    forEachHand(function()
        placeHeldSets()
        for set = 0, ALL do handPay[set], handBonus[set] = pay[held[set]], bonus[held[set]] end
        -- A card that is thrown away cannot come back, so take out the hands
        -- that contain it, one card at a time.
        for i = 0, 4 do
            local card = bit.lshift(1, i)
            for set = 0, ALL do
                if bit.band(set, card) == 0 then
                    handPay[set] = handPay[set] - handPay[set + card]
                    handBonus[set] = handBonus[set] - handBonus[set + card]
                end
            end
        end
        local best, bestSet = -1, 0
        for set = 0, ALL do
            local average = handPay[set] / draws[set]
            if average > best then best, bestSet = average, set end
        end
        totalPay, totalBonus = totalPay + best, totalBonus + handBonus[bestSet] / draws[bestSet]
        hands = hands + 1
    end)
    return totalPay / hands, totalBonus / hands
end

local failures = 0
local function check(name, share, expected)
    local ok = math.abs(share * 100 - expected) < 0.001
    if not ok then failures = failures + 1 end
    print(string.format("  %s %s: %.4f %%, expected %.3f %%", ok and "ok  " or "FAIL", name, share * 100, expected))
end

local one, oneEarns = perfectPlay(1)
local two, twoEarns = perfectPlay(2)
local bonusRounds = oneEarns / (1 + oneEarns - twoEarns)
check("one joker", one, 90.196)
check("two jokers", two, 123.743)
check("top bet with the extra joker", (1 - bonusRounds) * one + bonusRounds * two, 91.039)

-- Double-up with one joker: a win doubles the money, a red seven returns it.
local back = 0
for _, card in ipairs(poker.newDeck(1)) do
    back = back + ({ win = 2, keep = 1, lose = 0 })[poker.doubleUp(card, "big", machine.redSevenKeeps)]
end
check("double-up", back / 53, 98.1132)

os.exit(failures == 0 and 0 or 1)

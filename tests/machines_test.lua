local T = require("tests.lib")
local Machines = require("src.machines")
local test, eq = T.test, T.eq
local kulta, jokeri = Machines.kulta, Machines.jokeri

test("kulta: payouts match the original pay table", function()
    eq(Machines.payout(kulta, "two_pair", 1), 3)
    eq(Machines.payout(kulta, "straight_flush", 1), 20)
    eq(Machines.payout(kulta, "three_kind", 3), 6)
    eq(Machines.payout(kulta, "flush", 3), 15)
    eq(Machines.payout(kulta, "five_kind", 3), 60)
    eq(Machines.payout(kulta, "four_kind", 5), 75)
    eq(Machines.payout(kulta, "five_kind", 5), 100)
    eq(Machines.payout(kulta, nil, 5), 0)
end)

test("kulta: five of a kind has no payout at bets without the joker", function()
    eq(Machines.payout(kulta, "five_kind", 1), 0)
    eq(Machines.payout(kulta, "five_kind", 2), 0)
end)

test("jokeri: a hand pays its multiple of the bet, in cents", function()
    local multiples = {
        five_kind = 50, straight_flush = 30, four_kind = 15, full_house = 8,
        flush = 4, straight = 3, three_kind = 2, two_pair = 2,
    }
    for handId, multiple in pairs(multiples) do
        for bet, stake in ipairs({ 20, 40, 60, 80, 100 }) do
            eq(Machines.payout(jokeri, handId, bet), multiple * stake, handId .. " at bet " .. bet)
        end
    end
    eq(Machines.payout(jokeri, nil, 5), 0)
end)

test("amounts read as marks or as euros", function()
    eq(Machines.amount(kulta, 12), "12"); eq(Machines.amount(kulta, 0), "0")
    eq(Machines.amount(jokeri, 0), "0,00")
    eq(Machines.amount(jokeri, 20), "0,20")
    eq(Machines.amount(jokeri, 105), "1,05")
    eq(Machines.amount(jokeri, 12340), "123,40")
end)

test("round sums leave the decimals out", function()
    eq(Machines.roundSum(kulta, 5), "5 MK"); eq(Machines.roundSum(jokeri, 200), "2 €")
end)

test("the default machine is Jokeripokeri", function()
    eq(Machines[Machines.DEFAULT], jokeri)
end)

for _, id in ipairs({ "kulta", "jokeri" }) do
    local machine = Machines[id]

    test(id .. ": the best hand pays the main prize at the top bet, and nothing pays more", function()
        eq(machine.id, id)
        eq(Machines.payout(machine, "five_kind", #machine.stakes), machine.mainPrize)
        for _, entry in ipairs(machine.paytable) do
            T.truthy(Machines.payout(machine, entry.id, #machine.stakes) <= machine.mainPrize, entry.id)
        end
    end)

    test(id .. ": no hand pays less at a higher bet, or more than a better hand", function()
        for index, entry in ipairs(machine.paytable) do
            eq(#entry.pays, #machine.stakes, entry.id .. " bets")
            for bet = 1, #machine.stakes do
                local pays = Machines.payout(machine, entry.id, bet)
                T.truthy(bet == 1 or pays >= Machines.payout(machine, entry.id, bet - 1), entry.id .. " grows with the bet")
                local better = machine.paytable[index - 1]
                T.truthy(not better or not better.pays[bet] or better.pays[bet] >= pays, entry.id .. " order")
            end
        end
    end)
end

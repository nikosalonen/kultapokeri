local T = require("tests.lib")
local Game = require("src.game")
local Machines = require("src.machines")
local test, eq, hand = T.test, T.eq, T.hand

-- Returns a deck source that hands out prepared decks in order.
local function decks(...)
    local queue = { ... }
    return function()
        return hand(table.remove(queue, 1))
    end
end

local function newGame(options, bet)
    options = options or {}
    options.machine = Machines.kulta
    local game = Game.new(options)
    game.bet = bet or game.bet
    return game
end

-- Deals the first prepared deck and holds all five cards, so the draw keeps it.
local function dealAndKeep(game)
    game:deal()
    for i = 1, 5 do game:toggleHold(i) end
    return game:draw()
end

local TWO_PAIR = "Ah Ad Kc Kd 9s"      -- pays 3 at a 1 mk bet
local FULL_HOUSE = "Ah Ad Kc Kd Ks"    -- pays 10 x bet
local NOTHING = "2c 5d 9h Ks 7c"

test("deal takes the bet and deals five cards", function()
    local game = newGame({ deckSource = decks(NOTHING) }, 5)
    eq(game:deal().type, "deal")
    eq(game.pelit, 15, "pelit")
    eq(#game.hand, 5, "cards")
    eq(game.state, "hold")
end)

test("deal is refused without enough money", function()
    local game = newGame({ pelit = 2 }, 3)
    eq(game:deal(), nil)
    eq(game.state, "ready")
end)

test("a bet uses PELIT first and takes the rest from VOITOT", function()
    local game = newGame({ pelit = 1, voitot = 2, deckSource = decks(NOTHING) }, 3)
    eq(game:deal().type, "deal")
    eq(game.pelit, 0); eq(game.voitot, 0)
end)

test("a bet leaves VOITOT alone while PELIT covers it", function()
    local game = newGame({ pelit = 5, voitot = 7, deckSource = decks(NOTHING) }, 3)
    game:deal()
    eq(game.pelit, 2); eq(game.voitot, 7)
end)

test("the joker is in the deck only from a 3 mk bet up", function()
    for bet = 1, 5 do
        local asked
        local game = newGame({ deckSource = function(jokers)
            asked = jokers
            return hand(NOTHING)
        end }, bet)
        game:deal()
        eq(asked, bet >= 3 and 1 or 0, "bet " .. bet)
    end
end)

test("bet goes from 1 to 5 mk and wraps around", function()
    local game = newGame(nil, 1)
    for expected = 2, 5 do
        game:changeBet()
        eq(game.bet, expected)
    end
    game:changeBet()
    eq(game.bet, 1, "wrapped")
end)

test("bet cannot change in the middle of a hand", function()
    local game = newGame({ deckSource = decks(NOTHING) })
    game:deal()
    local before = game.bet
    eq(game:changeBet(), nil)
    eq(game.bet, before)
end)

test("draw replaces only the cards that are not held", function()
    local game = newGame({ deckSource = decks("Ah Ad 2c 3d 9s Kh Ks 5c") })
    game:deal()
    game:toggleHold(1)
    game:toggleHold(2)
    local event = game:draw()
    eq(#event.replaced, 3, "replaced count")
    eq(game.hand[1].rank, 14); eq(game.hand[2].rank, 14)
    eq(game.hand[3].rank, 13); eq(game.hand[4].rank, 13); eq(game.hand[5].rank, 5)
end)

test("toggling hold twice releases the card", function()
    local game = newGame({ deckSource = decks(NOTHING) })
    game:deal()
    game:toggleHold(3)
    game:toggleHold(3)
    eq(game.held[3], false)
end)

test("a winning draw leaves the win pending", function()
    local game = newGame({ deckSource = decks(TWO_PAIR) }, 1)
    local event = dealAndKeep(game)
    eq(event.handId, "two_pair")
    eq(event.collected, false)
    eq(game.win, 3, "win")
    eq(game.state, "won")
end)

test("a losing draw goes back to ready", function()
    local game = newGame({ deckSource = decks(NOTHING) })
    eq(dealAndKeep(game).handId, nil)
    eq(game.win, 0)
    eq(game.state, "ready")
end)

test("a win of 50 mk can be doubled, a bigger one goes straight to VOITOT", function()
    local fifty = newGame({ deckSource = decks(FULL_HOUSE) }, 5)
    eq(dealAndKeep(fifty).collected, false)
    eq(fifty.win, 50); eq(fifty.state, "won")

    local sixty = newGame({ deckSource = decks("Ah Ad Ac As Ks") }, 4)
    local event = dealAndKeep(sixty)
    eq(event.win, 60); eq(event.collected, true)
    eq(sixty.voitot, 60); eq(sixty.win, 0); eq(sixty.state, "ready")
end)

test("collect moves the win to VOITOT, not to PELIT", function()
    local game = newGame({ deckSource = decks(TWO_PAIR) }, 1)
    dealAndKeep(game)
    eq(game:collect().amount, 3)
    eq(game.voitot, 3); eq(game.pelit, 19)
    eq(game.win, 0); eq(game.state, "ready")
end)

test("double-up win doubles the pending win", function()
    local game = newGame({ deckSource = decks(TWO_PAIR, "Kh 2c") }, 1)
    dealAndKeep(game)
    game:startDouble()
    eq(game.state, "double")
    local event = game:guess("big")
    eq(event.won, true); eq(event.card.rank, 13); eq(event.collected, false)
    eq(game.win, 6)
    eq(game.state, "won")
end)

test("doubling past 50 mk ends the double-up and collects the win", function()
    local game = newGame({ deckSource = decks(FULL_HOUSE, "2c") }, 5)
    dealAndKeep(game)
    game:startDouble()
    local event = game:guess("small")
    eq(event.win, 100); eq(event.collected, true)
    eq(game.voitot, 100); eq(game.state, "ready")
end)

test("double-up loss clears the win", function()
    local game = newGame({ voitot = 4, deckSource = decks(TWO_PAIR, "3h") }, 1)
    dealAndKeep(game)
    game:startDouble()
    local event = game:guess("big")
    eq(event.won, false); eq(event.collected, false)
    eq(game.win, 0); eq(game.voitot, 4)
    eq(game.state, "ready")
end)

test("once TUPLAUS is pressed the win cannot be collected any more", function()
    local game = newGame({ deckSource = decks(TWO_PAIR) }, 1)
    dealAndKeep(game)
    game:startDouble()
    eq(game:collect(), nil)
    eq(game.state, "double")
end)

test("pay out empties VOITOT and leaves PELIT", function()
    local game = newGame({ pelit = 5, voitot = 30 })
    eq(game:payOut().amount, 30)
    eq(game.voitot, 0); eq(game.pelit, 5)
    eq(game:payOut(), nil, "nothing left to pay")
end)

test("wins cannot be paid out in the middle of a hand", function()
    local game = newGame({ voitot = 30, deckSource = decks(NOTHING) })
    game:deal()
    eq(game:payOut(), nil)
    eq(game.voitot, 30)
end)

test("coins go to PELIT", function()
    local game = newGame({ pelit = 0 })
    game:insertCoin(1); game:insertCoin(5)
    eq(game.pelit, 6); eq(game.voitot, 0)
end)

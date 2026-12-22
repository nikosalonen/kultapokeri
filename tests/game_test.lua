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
    eq(event.result, "win"); eq(event.card.rank, 13); eq(event.collected, false)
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
    eq(event.result, "lose"); eq(event.collected, false)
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

---------------------------------------------------------------------------
-- Jokeripokeri. Money is in cents.

-- Returns a game with prepared decks, and the list of joker counts asked for.
local function jokeriGame(bet, ...)
    local source, asked = decks(...), {}
    local game = Game.new({ machine = Machines.jokeri, deckSource = function(jokers)
        table.insert(asked, jokers)
        return source()
    end })
    game.bet = bet
    return game, asked
end

local STRAIGHT_FLUSH = "9h 10h Jh Qh Kh"
local FLUSH = "2h 5h 9h Jh Kh"

test("jokeri: starts with 10 euros and a 60 cent bet", function()
    local game = Game.new({ machine = Machines.jokeri })
    eq(game.pelit, 1000); eq(game.voitot, 0); eq(game:stake(), 60)
end)

test("jokeri: every bet costs its stake and has one joker in the deck", function()
    for bet, stake in ipairs({ 20, 40, 60, 80, 100 }) do
        local game, asked = jokeriGame(bet, NOTHING)
        game:deal()
        eq(game.pelit, 1000 - stake, "bet " .. bet); eq(asked[1], 1, "jokers at bet " .. bet)
    end
end)

test("jokeri: a full house at the top bet adds a joker to the next round only", function()
    local game, asked = jokeriGame(5, FULL_HOUSE, NOTHING, NOTHING)
    eq(dealAndKeep(game).extraJoker, true); game:collect()
    eq(game.extraJoker, true)
    game.bet = 1; dealAndKeep(game)
    eq(game.extraJoker, false)
    dealAndKeep(game)
    eq(table.concat(asked, " "), "1 2 1")
end)

test("jokeri: the extra joker needs the top bet and at least a full house", function()
    eq(dealAndKeep((jokeriGame(4, FULL_HOUSE))).extraJoker, nil)
    eq(dealAndKeep((jokeriGame(5, FLUSH))).extraJoker, nil)
    eq(dealAndKeep((jokeriGame(5, STRAIGHT_FLUSH))).extraJoker, true)
end)

test("jokeri: a round with the extra joker can win the next one", function()
    local game, asked = jokeriGame(5, FULL_HOUSE, FULL_HOUSE, NOTHING)
    dealAndKeep(game); game:collect()
    eq(dealAndKeep(game).extraJoker, true); game:collect()
    game:deal()
    eq(table.concat(asked, " "), "1 2 2")
end)

test("jokeri: the extra joker is also in the deck of that round's double-up", function()
    local game, asked = jokeriGame(5, FULL_HOUSE, TWO_PAIR, "2c")
    dealAndKeep(game); game:collect(); dealAndKeep(game)
    game:startDouble(); game:guess("small")
    eq(table.concat(asked, " "), "1 2 2")
end)

test("jokeri: doubling the win that earned the extra joker does not use it", function()
    local game, asked = jokeriGame(5, FULL_HOUSE, "2c", NOTHING)
    dealAndKeep(game); game:startDouble(); game:guess("big")
    game:deal()
    eq(table.concat(asked, " "), "1 1 2")
end)

test("jokeri: hasExtraJoker is true from winning it until its round is over", function()
    local game = jokeriGame(5, FULL_HOUSE, TWO_PAIR)
    eq(game:hasExtraJoker(), false)
    dealAndKeep(game); eq(game:hasExtraJoker(), true, "won")
    game:collect(); eq(game:hasExtraJoker(), true, "waiting for the next deal")
    dealAndKeep(game); eq(game:hasExtraJoker(), true, "its win is still pending")
    game:collect(); eq(game:hasExtraJoker(), false, "round over")
    game:changeBet(); eq(game:hasExtraJoker(), false)
end)

test("jokeri: a red seven ends the double-up and keeps the win", function()
    local game = jokeriGame(5, TWO_PAIR, "7h")
    dealAndKeep(game); game:startDouble()
    local event = game:guess("big")
    eq(event.result, "keep"); eq(event.win, 200); eq(event.collected, true)
    eq(game.voitot, 200); eq(game.win, 0); eq(game.state, "ready")
end)

test("jokeri: a black seven loses", function()
    local game = jokeriGame(5, TWO_PAIR, "7s")
    dealAndKeep(game); game:startDouble()
    local event = game:guess("small")
    eq(event.result, "lose"); eq(event.win, 0); eq(event.collected, false)
    eq(game.voitot, 0); eq(game.state, "ready")
end)

test("jokeri: a joker doubles the win whichever way you guess", function()
    for _, choice in ipairs({ "small", "big" }) do
        local game = jokeriGame(5, TWO_PAIR, "JO")
        dealAndKeep(game); game:startDouble()
        eq(game:guess(choice).result, "win"); eq(game.win, 400); eq(game.state, "won")
    end
end)

test("jokeri: 24 euros can be doubled, 30 euros goes straight to VOITOT", function()
    eq(dealAndKeep((jokeriGame(4, STRAIGHT_FLUSH))).collected, false)
    local game = jokeriGame(5, STRAIGHT_FLUSH)
    eq(dealAndKeep(game).collected, true); eq(game.voitot, 3000)
end)

test("kulta: no extra joker, and no joker in the double-up deck", function()
    local asked = {}
    local source = decks(FULL_HOUSE, "7h")
    local game = newGame({ deckSource = function(jokers)
        table.insert(asked, jokers)
        return source()
    end }, 5)
    eq(dealAndKeep(game).extraJoker, nil); eq(game:hasExtraJoker(), false)
    game:startDouble()
    eq(game:guess("big").result, "lose", "a red seven loses here")
    eq(table.concat(asked, " "), "1 0")
end)

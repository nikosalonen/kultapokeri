local T = require("tests.lib")
local Game = require("src.game")
local test, eq, hand = T.test, T.eq, T.hand

-- Returns a deck source that hands out prepared decks in order.
local function decks(...)
    local queue = { ... }
    return function()
        return hand(table.remove(queue, 1))
    end
end

-- Deals the prepared two-pair hand and holds all five cards, so the draw keeps it.
local function dealAndKeep(game)
    game:deal()
    for i = 1, 5 do game:toggleHold(i) end
    return game:draw()
end

local function newGame(options)
    options = options or {}
    options.credits = options.credits or 2000
    return Game.new(options)
end

test("deal takes the bet and deals five cards", function()
    local game = newGame({ deckSource = decks("2c 3d 4h 5s 7c 8d 9h") })
    game.betIndex = #Game.BETS
    local event = game:deal()
    eq(event.type, "deal")
    eq(game.credits, 2000 - Game.BETS[#Game.BETS], "credits")
    eq(#game.hand, 5, "cards")
    eq(game.state, "hold")
end)

test("deal is refused without enough credits", function()
    local game = newGame({ credits = 10 })
    eq(game:deal(), nil)
    eq(game.state, "ready")
end)

test("bet cycles through the levels and wraps around", function()
    local game = newGame()
    game.betIndex = 1
    for i = 2, #Game.BETS do
        game:changeBet()
        eq(game:bet(), Game.BETS[i])
    end
    game:changeBet()
    eq(game:bet(), Game.BETS[1], "wrapped")
end)

test("bet cannot change in the middle of a hand", function()
    local game = newGame({ deckSource = decks("2c 3d 4h 5s 7c") })
    game:deal()
    local before = game.betIndex
    eq(game:changeBet(), nil)
    eq(game.betIndex, before)
end)

test("draw replaces only the cards that are not held", function()
    local game = newGame({ deckSource = decks("Ah Ad 2c 3d 9s Kh Ks 5c") })
    game:deal()
    game:toggleHold(1)
    game:toggleHold(2)
    local event = game:draw()
    eq(event.type, "draw")
    eq(#event.replaced, 3, "replaced count")
    eq(game.hand[1].rank, 14); eq(game.hand[2].rank, 14)
    eq(game.hand[3].rank, 13); eq(game.hand[4].rank, 13); eq(game.hand[5].rank, 5)
end)

test("toggling hold twice releases the card", function()
    local game = newGame({ deckSource = decks("2c 3d 4h 5s 7c") })
    game:deal()
    game:toggleHold(3)
    game:toggleHold(3)
    eq(game.held[3], false)
end)

test("a winning draw leaves the win pending", function()
    local game = newGame({ deckSource = decks("Ah Ad 2c 3d 9s Kh Ks 5c") })
    game.betIndex = 1
    game:deal()
    game:toggleHold(1); game:toggleHold(2)
    local event = game:draw()
    eq(event.handId, "two_pair")
    eq(game.win, Game.BETS[1], "win")
    eq(game.state, "won")
end)

test("a losing draw goes back to ready", function()
    local game = newGame({ deckSource = decks("2c 3d 4h 5s 9c Jd Qh Ks 6d 8h") })
    game:deal()
    local event = game:draw()
    eq(event.handId, nil)
    eq(game.win, 0)
    eq(game.state, "ready")
end)

test("collect moves the win to credits", function()
    local game = newGame({ deckSource = decks("Ah Ad Kc Kd 9s") })
    game.betIndex = 1
    dealAndKeep(game)
    local before = game.credits
    local event = game:collect()
    eq(event.amount, Game.BETS[1])
    eq(game.credits, before + Game.BETS[1])
    eq(game.win, 0)
    eq(game.state, "ready")
end)

test("double-up win doubles the pending win", function()
    local game = newGame({ deckSource = decks("Ah Ad Kc Kd 9s", "Kh 2c") })
    game.betIndex = 1
    dealAndKeep(game)
    game:startDouble()
    eq(game.state, "double")
    local event = game:guess("big")
    eq(event.won, true)
    eq(event.card.rank, 13)
    eq(game.win, Game.BETS[1] * 2)
    eq(game.state, "won")
end)

test("double-up loss clears the win", function()
    local game = newGame({ deckSource = decks("Ah Ad Kc Kd 9s", "3h") })
    dealAndKeep(game)
    game:startDouble()
    local before = game.credits
    local event = game:guess("big")
    eq(event.won, false)
    eq(game.win, 0)
    eq(game.credits, before, "credits unchanged")
    eq(game.state, "ready")
end)

test("double-up cards are remembered, newest last", function()
    local game = newGame({ deckSource = decks("Ah Ad Kc Kd 9s", "Kh", "Qs") })
    dealAndKeep(game)
    game:startDouble(); game:guess("big")
    game:startDouble(); game:guess("big")
    eq(#game.doubleHistory, 2)
    eq(game.doubleHistory[2].rank, 12)
end)

test("double-up is refused once the win reaches the limit", function()
    local game = newGame({ deckSource = decks("Ah Ad Kc Kd 9s") })
    dealAndKeep(game)
    game.win = Game.DOUBLE_LIMIT
    eq(game:startDouble(), nil)
    eq(game.state, "won")
end)

test("inserting a coin adds credits", function()
    local game = newGame()
    game:insertCoin()
    eq(game.credits, 2000 + Game.COIN)
end)

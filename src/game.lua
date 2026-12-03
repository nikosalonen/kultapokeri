-- Game state machine. No drawing or sound here: every action returns an event
-- table describing what happened (or nil when the action is not allowed now),
-- and the screen and sound code react to those events.
--
-- States:
--   ready   waiting for a new deal (bet can change)
--   hold    first five cards dealt, player picks cards to hold
--   won     a win is pending: collect it or double it
--   double  double-up card is face down, player guesses small or big
--
-- Money is in pennies (100 = 1,00 mk).

local poker = require("src.poker")

local Game = {}
Game.__index = Game

Game.BETS = { 20, 40, 60, 80, 100 }
Game.COIN = 500            -- one 5 mk coin
Game.START_CREDITS = 2000
Game.DOUBLE_LIMIT = 20000  -- no more doubling once the win reaches 200,00 mk
Game.HISTORY_SIZE = 6

local function defaultDeckSource(randomInt)
    return function(withJoker)
        return poker.shuffle(poker.newDeck(withJoker), randomInt)
    end
end

-- options.deckSource(withJoker) returns a shuffled deck; tests pass fixed decks.
function Game.new(options)
    options = options or {}
    local self = setmetatable({}, Game)
    self.deckSource = options.deckSource or defaultDeckSource(options.randomInt)
    self.credits = options.credits or Game.START_CREDITS
    self.betIndex = #Game.BETS
    self.state = "ready"
    self.hand = {}
    self.held = { false, false, false, false, false }
    self.handId = nil
    self.win = 0
    self.doubleHistory = {}
    return self
end

function Game:bet()
    return Game.BETS[self.betIndex]
end

function Game:canDeal()
    return self.state == "ready" and self.credits >= self:bet()
end

function Game:canDouble()
    return self.state == "won" and self.win < Game.DOUBLE_LIMIT
end

function Game:insertCoin()
    self.credits = self.credits + Game.COIN
    return { type = "coin", amount = Game.COIN }
end

function Game:changeBet()
    if self.state ~= "ready" then return nil end
    self.betIndex = self.betIndex % #Game.BETS + 1
    return { type = "bet", bet = self:bet() }
end

function Game:deal()
    if not self:canDeal() then return nil end
    self.credits = self.credits - self:bet()
    self.deck = self.deckSource(true)
    self.nextCard = 1
    self.hand = {}
    for i = 1, 5 do
        self.hand[i] = self:takeCard()
        self.held[i] = false
    end
    self.handId = nil
    self.win = 0
    self.state = "hold"
    return { type = "deal", replaced = { 1, 2, 3, 4, 5 } }
end

function Game:takeCard()
    local card = self.deck[self.nextCard]
    self.nextCard = self.nextCard + 1
    return card
end

function Game:toggleHold(index)
    if self.state ~= "hold" or not self.hand[index] then return nil end
    self.held[index] = not self.held[index]
    return { type = "hold", index = index, held = self.held[index] }
end

function Game:draw()
    if self.state ~= "hold" then return nil end
    local replaced = {}
    for i = 1, 5 do
        if not self.held[i] then
            self.hand[i] = self:takeCard()
            table.insert(replaced, i)
        end
    end
    self.handId = poker.evaluate(self.hand)
    self.win = poker.payout(self.handId, self:bet())
    self.state = self.win > 0 and "won" or "ready"
    return { type = "draw", replaced = replaced, handId = self.handId, win = self.win }
end

function Game:collect()
    if self.state ~= "won" and self.state ~= "double" then return nil end
    local amount = self.win
    self.credits = self.credits + amount
    self.win = 0
    self.state = "ready"
    return { type = "collect", amount = amount }
end

function Game:startDouble()
    if not self:canDouble() then return nil end
    self.state = "double"
    return { type = "double_start", win = self.win }
end

-- choice is "small" or "big"
function Game:guess(choice)
    if self.state ~= "double" then return nil end
    local card = self.deckSource(false)[1]
    table.insert(self.doubleHistory, card)
    if #self.doubleHistory > Game.HISTORY_SIZE then
        table.remove(self.doubleHistory, 1)
    end
    local won = poker.doubleUpWins(card, choice)
    if won then
        self.win = self.win * 2
        self.state = "won"
    else
        self.win = 0
        self.state = "ready"
    end
    return { type = "double_result", card = card, won = won, win = self.win }
end

return Game

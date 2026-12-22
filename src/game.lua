-- Game state machine. No drawing or sound here: every action returns an event
-- table describing what happened (or nil when the action is not allowed now),
-- and the screen and sound code react to those events.
--
-- States:
--   ready   waiting for a new deal (bet can change)
--   hold    first five cards dealt, player picks cards to hold
--   won     a win is pending: collect it or double it
--   double  double-up card is face down, player must guess small or big
--
-- Money is in whole marks and sits in two places, as on the original machine:
-- `pelit` is money the player has inserted, `voitot` is collected wins.

local poker = require("src.poker")

local Game = {}
Game.__index = Game

Game.START_PELIT = 20
Game.START_BET = 3
Game.COINS = { 1, 5 }
Game.DOUBLE_MAX = 50   -- a bigger win cannot be doubled and is collected at once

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
    self.pelit = options.pelit or Game.START_PELIT
    self.voitot = options.voitot or 0
    self.bet = Game.START_BET
    self.state = "ready"
    self.hand = {}
    self.held = { false, false, false, false, false }
    self.handId = nil
    self.win = 0
    return self
end

function Game:money()
    return self.pelit + self.voitot
end

function Game:usesJoker()
    return self.bet >= poker.JOKER_MIN_BET
end

function Game:canDeal()
    return self.state == "ready" and self:money() >= self.bet
end

function Game:canPayOut()
    return self.state == "ready" and self.voitot > 0
end

function Game:insertCoin(value)
    self.pelit = self.pelit + value
    return { type = "coin", amount = value }
end

function Game:changeBet()
    if self.state ~= "ready" then return nil end
    self.bet = self.bet % poker.MAX_BET + 1
    return { type = "bet", bet = self.bet }
end

function Game:deal()
    if not self:canDeal() then return nil end
    local fromPelit = math.min(self.pelit, self.bet)
    self.pelit = self.pelit - fromPelit
    self.voitot = self.voitot - (self.bet - fromPelit)

    self.deck = self.deckSource(self:usesJoker())
    self.nextCard = 1
    self.hand = {}
    for i = 1, 5 do
        self.hand[i] = self:takeCard()
        self.held[i] = false
    end
    self.handId = nil
    self.win = 0
    self.state = "hold"
    return { type = "deal" }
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
    local win = poker.payout(self.handId, self.bet)
    return {
        type = "draw", replaced = replaced, handId = self.handId,
        win = win, collected = self:settle(win),
    }
end

-- Leaves a win pending, or collects it when it is too big to double.
-- Returns true when the win was collected.
function Game:settle(win)
    self.win = win
    self.state = win > 0 and "won" or "ready"
    if win > Game.DOUBLE_MAX then
        self:collect()
        return true
    end
    return false
end

function Game:collect()
    if self.state ~= "won" then return nil end
    local amount = self.win
    self.voitot = self.voitot + amount
    self.win = 0
    self.state = "ready"
    return { type = "collect", amount = amount }
end

-- Pays the collected wins out of the machine.
function Game:payOut()
    if not self:canPayOut() then return nil end
    local amount = self.voitot
    self.voitot = 0
    return { type = "payout", amount = amount }
end

function Game:startDouble()
    if self.state ~= "won" then return nil end
    self.state = "double"
    return { type = "double_start", win = self.win }
end

-- choice is "small" or "big"
function Game:guess(choice)
    if self.state ~= "double" then return nil end
    local card = self.deckSource(false)[1]
    local won = poker.doubleUpWins(card, choice)
    local win = won and self.win * 2 or 0
    return { type = "double_result", card = card, won = won, win = win, collected = self:settle(win) }
end

return Game

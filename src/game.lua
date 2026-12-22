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
-- Money is a whole number of the machine's unit (marks or cents) and sits in two
-- places, as on the original machine: `pelit` is money the player has inserted,
-- `voitot` is collected wins. `bet` is a step from 1 to 5; stake() is its price.

local poker = require("src.poker")
local Machines = require("src.machines")

local Game = {}
Game.__index = Game

local function defaultDeckSource(randomInt)
    return function(jokers)
        return poker.shuffle(poker.newDeck(jokers), randomInt)
    end
end

-- options.machine is one of src/machines.lua. options.deckSource(jokers) returns
-- a shuffled deck with that many jokers; tests pass fixed decks.
function Game.new(options)
    local self = setmetatable({}, Game)
    self.machine = assert(options.machine, "a game needs a machine")
    self.deckSource = options.deckSource or defaultDeckSource(options.randomInt)
    self.pelit = options.pelit or self.machine.startMoney
    self.voitot = options.voitot or 0
    self.extraJoker = options.extraJoker or false   -- one more joker in the next round's deck
    self.roundJokers = 0                            -- jokers in this round's deck
    self.bet = self.machine.startBet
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

function Game:stake()
    return self.machine.stakes[self.bet]
end

-- True from winning the extra joker until the round that uses it is over.
function Game:hasExtraJoker()
    return self.extraJoker or (self.state ~= "ready" and self.roundJokers > self.machine.jokers[self.bet])
end

function Game:canDeal()
    return self.state == "ready" and self:money() >= self:stake()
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
    self.bet = self.bet % #self.machine.stakes + 1
    return { type = "bet", bet = self.bet }
end

function Game:deal()
    if not self:canDeal() then return nil end
    local stake = self:stake()
    local fromPelit = math.min(self.pelit, stake)
    self.pelit = self.pelit - fromPelit
    self.voitot = self.voitot - (stake - fromPelit)

    self.roundJokers = self.machine.jokers[self.bet] + (self.extraJoker and 1 or 0)
    self.extraJoker = false
    self.deck = self.deckSource(self.roundJokers)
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
    local extraJokerHands = self.machine.extraJokerHands
    if extraJokerHands and extraJokerHands[self.handId] and self.bet == #self.machine.stakes then
        self.extraJoker = true
    end
    local win = Machines.payout(self.machine, self.handId, self.bet)
    return {
        type = "draw", replaced = replaced, handId = self.handId,
        win = win, collected = self:settle(win), extraJoker = self.extraJoker or nil,
    }
end

-- Leaves a win pending, or collects it when it is too big to double or when
-- doubling is over. Returns true when the win was collected.
function Game:settle(win, doublingIsOver)
    self.win = win
    self.state = win > 0 and "won" or "ready"
    if win > self.machine.doubleMax or doublingIsOver then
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

-- choice is "small" or "big". The event's result is "win", "keep" (the win stays
-- as it was and is collected) or "lose".
function Game:guess(choice)
    if self.state ~= "double" then return nil end
    local card = self.deckSource(self.machine.jokerInDouble and self.roundJokers or 0)[1]
    local result = poker.doubleUp(card, choice, self.machine.redSevenKeeps)
    local win = ({ win = self.win * 2, keep = self.win, lose = 0 })[result]
    return {
        type = "double_result", card = card, result = result,
        win = win, collected = self:settle(win, result == "keep"),
    }
end

return Game

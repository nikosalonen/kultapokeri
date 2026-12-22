-- Moves the cards on the screen the way the original machine does. Pure Lua:
-- it only tracks positions, and src/screen.lua draws them. The movements and
-- their timing were read frame by frame from a video of the machine.
--
-- Each movement is a script (a coroutine) that starts tweens and waits. The
-- game's rules never depend on it: the result is known before the cards move.
--
--   slots[i]  a card lying in the row: { card, back, drop }
--             back = its back is showing; drop = how far the back has slid down
--   flyers    loose card backs on the move: { x, y, under }
--             under = passes below the deck; other cards pass over it
--   deck      the pack: { x, y, visible }

local Picture = require("src.picture")

local Dealer = {}
Dealer.__index = Dealer

local STEP = 1 / 120           -- movements are advanced in small, even steps
local HURRY_SPEED = 5
local SHUFFLE_X, SHUFFLE_Y = 40, 7   -- how far a shuffled card slides out
local GLIMPSE = 0.3                    -- how much of an exciting last card shows first
local MIDDLE = 3               -- the double-up card goes to the middle slot
local FALL = Picture.CARD_H + 6   -- far enough to hide a card behind the strip

-- onEvent(name) is called for sounds: shuffle, drop, fan, flip, discard,
-- suspense and riffle.
function Dealer.new(onEvent)
    return setmetatable({
        onEvent = onEvent or function() end,
        slots = {}, flyers = {}, tweens = {},
        deck = { x = Picture.DECK_X, y = Picture.DECK_Y, visible = true },
        clock = 0, wakeAt = 0,
    }, Dealer)
end

function Dealer:busy()
    return self.script ~= nil
end

-- Plays the rest of the current movement faster.
function Dealer:hurry()
    self.hurried = self:busy()
end

-- Clears the table at once, whatever was moving.
function Dealer:clear()
    self.script, self.onDone, self.hurried = nil, nil, false
    self.slots, self.flyers, self.tweens = {}, {}, {}
    self.deck.x, self.deck.y, self.deck.visible = Picture.DECK_X, Picture.DECK_Y, true
end

---------------------------------------------------------------------------
-- Building blocks for the scripts

function Dealer:run(script, onDone)
    self.script = coroutine.create(script)
    self.onDone = onDone
    self.wakeAt = self.clock
    self.hurried = false
end

local function wait(seconds)
    coroutine.yield(seconds)
end

-- Moves an object's values to the target. A new tween replaces the object's old one.
function Dealer:tween(object, target, seconds)
    for i = #self.tweens, 1, -1 do
        if self.tweens[i].object == object then table.remove(self.tweens, i) end
    end
    local from = {}
    for key in pairs(target) do from[key] = object[key] end
    table.insert(self.tweens, { object = object, from = from, to = target, start = self.wakeAt, seconds = seconds })
end

function Dealer:removeFlyer(flyer)
    for i, other in ipairs(self.flyers) do
        if other == flyer then
            table.remove(self.flyers, i)
            return
        end
    end
end

function Dealer:update(dt)
    local remaining = dt * (self.hurried and HURRY_SPEED or 1)
    while remaining > 0 do
        self:advance(math.min(remaining, STEP))
        remaining = remaining - STEP
    end
end

function Dealer:advance(dt)
    self.clock = self.clock + dt
    for i = #self.tweens, 1, -1 do
        local tween = self.tweens[i]
        local progress = math.min(1, (self.clock - tween.start) / tween.seconds)
        for key, to in pairs(tween.to) do
            tween.object[key] = tween.from[key] + (to - tween.from[key]) * progress
        end
        if progress >= 1 then table.remove(self.tweens, i) end
    end
    if self.script and self.clock >= self.wakeAt then
        local ok, pause = coroutine.resume(self.script)
        if not ok then error(pause) end
        if coroutine.status(self.script) == "dead" then
            local onDone = self.onDone
            self.script, self.onDone, self.hurried = nil, nil, false
            if onDone then onDone() end
        else
            -- Counted from the planned time, not from now, so that small
            -- overruns do not add up over a long movement.
            self.wakeAt = self.wakeAt + pause
        end
    end
end

-- Each round slides the top card off the deck and tucks it in underneath. The
-- original makes four swishes, about a quarter of a second apart.
function Dealer:shuffle()
    for _ = 1, 4 do
        self.onEvent("shuffle")
        local home = { x = self.deck.x, y = self.deck.y }
        local top = { x = home.x, y = home.y }
        table.insert(self.flyers, top)
        self:tween(top, { x = home.x + SHUFFLE_X, y = home.y + SHUFFLE_Y }, 0.12)
        wait(0.13)
        top.under = true
        self:tween(top, home, 0.12)
        wait(0.13)
        self:removeFlyer(top)
    end
end

function Dealer:sendDeckTo(x, seconds)
    self:tween(self.deck, { x = x }, seconds)
end

-- Lets the top card fall from the travelling deck into a slot.
function Dealer:dropFromDeck(slot, card, seconds)
    local flyer = { x = Picture.cardX(slot), y = self.deck.y }
    table.insert(self.flyers, flyer)
    self:tween(flyer, { y = Picture.CARD_Y }, seconds)
    return function()
        self:removeFlyer(flyer)
        self.slots[slot] = { card = card, back = true, drop = 0 }
        self.onEvent("drop")
    end
end

function Dealer:turnUp(slot, silent)
    self.slots[slot].back = false
    if not silent then self.onEvent("flip") end
end

-- Slides the back down behind the bottom strip, showing the face from the top.
function Dealer:peel(slot, seconds)
    self:tween(self.slots[slot], { drop = FALL }, seconds)
    wait(seconds)
    self:turnUp(slot)
end

function Dealer:turnDown(slots)
    for _, slot in ipairs(slots) do
        local card = self.slots[slot]
        if card then card.back, card.drop = true, 0 end
    end
    self.onEvent("flip")
end

---------------------------------------------------------------------------
-- Movements

-- New hand: shuffle, then the deck runs along the row and drops five cards.
-- They turn over one by one while the deck returns.
function Dealer:deal(cards, onDone, options)
    local withShuffle = not (options and options.noShuffle)
    self.slots = {}
    self:run(function()
        if withShuffle then
            self:shuffle()
            wait(0.1)
        end
        local landing = nil
        for slot = 1, 5 do
            self:sendDeckTo(Picture.cardX(slot), slot == 1 and 0.08 or 0.2)
            wait(slot == 1 and 0.08 or 0.2)
            if landing then landing() end
            landing = self:dropFromDeck(slot, cards[slot], 0.19)
        end
        wait(0.2)
        landing()
        self:sendDeckTo(Picture.DECK_X, 0.40)
        self.onEvent("fan")   -- one long swish for all five cards
        for slot = 1, 5 do
            wait(0.08)
            self:turnUp(slot, true)
        end
        wait(0.15)
    end, onDone)
end

-- Draw: the unwanted cards turn over and fall out, then new ones are dropped in.
-- With options.suspense the last card stays face down for a moment and is then
-- peeled slowly.
function Dealer:replace(hand, slots, onDone, options)
    local suspense = options and options.suspense
    self:run(function()
        if #slots == 0 then
            wait(0.2)
            return
        end
        wait(0.25)
        self:turnDown(slots)
        wait(0.13)
        for _, slot in ipairs(slots) do
            self.slots[slot] = nil
            local flyer = { x = Picture.cardX(slot), y = Picture.CARD_Y }
            table.insert(self.flyers, flyer)
            self:tween(flyer, { y = Picture.CARD_Y + FALL }, 0.2)
            self.onEvent("discard")
            wait(0.24)
            self:removeFlyer(flyer)
        end

        for index, slot in ipairs(slots) do
            local seconds = 0.15 + 0.0012 * math.abs(Picture.cardX(slot) - self.deck.x)
            self:sendDeckTo(Picture.cardX(slot), seconds)
            wait(seconds)
            local last = index == #slots
            local landing = self:dropFromDeck(slot, hand[slot], 0.19)
            -- The last card takes the whole pack with it, as on the original.
            if last then self.deck.visible = false end
            wait(0.2)
            landing()
            if not last then
                self:turnUp(slot)
            elseif suspense then
                -- Two knocks, a pause, a glimpse of the card, a pause, the rest.
                self.onEvent("suspense")
                wait(0.85)
                self.onEvent("suspense")
                self:tween(self.slots[slot], { drop = FALL * GLIMPSE }, 0.2)
                wait(0.85)
                self.onEvent("suspense")
                self:peel(slot, 0.3)
            else
                wait(0.15)
                self:peel(slot, 0.15)
            end
        end
        self.deck.x, self.deck.visible = Picture.DECK_X, true
        wait(0.3)
    end, onDone)
end

-- Double-up: every card goes back to the deck, and one new card slides out
-- face down to the middle.
function Dealer:startDouble(onDone)
    self:run(function()
        self:turnDown({ 1, 2, 3, 4, 5 })
        wait(0.15)
        local middleX = Picture.cardX(MIDDLE)
        for slot = 1, 5 do
            if self.slots[slot] then
                local flyer = { x = Picture.cardX(slot), y = Picture.CARD_Y }
                table.insert(self.flyers, flyer)
                self:tween(flyer, { x = middleX }, 0.35)
                self.slots[slot] = nil
            end
        end
        local again = #self.flyers == 1   -- the win has been doubled before
        if not again then
            self.onEvent("discard")
            wait(0.36)
        end
        local pack = self.flyers[#self.flyers]
        self.flyers = { pack }
        self:tween(pack, { x = Picture.DECK_X, y = Picture.DECK_Y }, 0.3)
        self.onEvent("discard")
        wait(0.32)
        self.flyers = {}
        if again then
            -- The original drums up tension here with a second of noise.
            self.onEvent("riffle")
            wait(1.1)
        end

        self:shuffle()
        wait(0.1)
        local flyer = { x = Picture.DECK_X, y = Picture.DECK_Y }
        self.flyers = { flyer }
        self:tween(flyer, { x = middleX, y = Picture.CARD_Y }, 0.35)
        wait(0.36)
        self.flyers = {}
        self.slots[MIDDLE] = { back = true, drop = 0 }
        self.onEvent("drop")
    end, onDone)
end

function Dealer:revealDouble(card, onDone)
    self:run(function()
        self.slots[MIDDLE].card = card
        self:peel(MIDDLE, 0.12)
        wait(0.15)
    end, onDone)
end

return Dealer

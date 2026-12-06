-- The machine's screen and button panel: drawing, animations and input.
-- Positions come from src/layout.lua: the CRT screen is the top part of the
-- virtual canvas (L.screenH px) and the physical button panel is below it.

local poker = require("src.poker")
local Sprites = require("src.sprites")

local UI = {}
UI.__index = UI

local C = {
    screen = { 0.00, 0.00, 0.62 },
    box = { 0.00, 0.00, 0.34 },
    boxEdge = { 0.33, 0.33, 1.00 },
    yellow = { 1.00, 1.00, 0.33 },
    white = { 1.00, 1.00, 1.00 },
    cyan = { 0.33, 1.00, 1.00 },
    red = { 0.72, 0.00, 0.00 },
    lightRed = { 1.00, 0.36, 0.36 },
    green = { 0.33, 1.00, 0.33 },
    grey = { 0.62, 0.62, 0.66 },
    shadow = { 0.00, 0.00, 0.00, 0.45 },
}

local BUTTON = {
    white = { 0.92, 0.92, 0.86 },
    blue = { 0.35, 0.60, 1.00 },
    green = { 0.30, 0.90, 0.30 },
    yellow = { 1.00, 0.85, 0.15 },
    red = { 1.00, 0.25, 0.20 },
    orange = { 1.00, 0.55, 0.10 },
    gold = { 1.00, 0.78, 0.25 },
}

local DEAL_INTERVAL = 0.11
local FLIP_TIME = 0.09
local TICK_INTERVAL = 0.025
local REVEAL_DELAY = 0.7
local PRESS_TIME = 0.12

local MARQUEE = "KULTAPOKERI   *   JOKERI KÄY MINKÄ TAHANSA KORTIN TILALLE   *   "
    .. "TUPLAUS: PIENI A-6, ISO 8-K, SEISKA HÄVIÄÄ   *   "
    .. "K = LISÄÄ RAHAA   M = ÄÄNET   F = KOKO RUUTU   *   ONNEA PELIIN!   *   "

local function money(pennies)
    return string.format("%d,%02d", math.floor(pennies / 100), pennies % 100)
end
UI.money = money

local function dim(colour, amount)
    return { colour[1] * amount, colour[2] * amount, colour[3] * amount }
end

function UI.new(game, sprites, sound, font, layout)
    local self = setmetatable({}, UI)
    self.L = layout
    self.game, self.sprites, self.sound, self.font = game, sprites, sound, font
    self.time = 0
    self.slots = {}
    for i = 1, 5 do self.slots[i] = { face = false, flip = 0 } end
    self.queue = {}
    self.queueTimer = 0
    self.cardArea = "hand"     -- "hand" or "double"
    self.doubleFace = false
    self.doubleFlip = 0
    self.displayCredits = game.credits
    self.displayWin = 0
    self.pressed = {}
    self.marqueeX = layout.w
    self.usingTouch = false
    return self
end

function UI:setLayout(layout)
    self.L = layout
end

---------------------------------------------------------------------------
-- Text helpers

function UI:text(str, x, y, colour, scale)
    love.graphics.setColor(colour)
    love.graphics.print(str, math.floor(x), math.floor(y), 0, scale or 1, scale or 1)
end

function UI:textWidth(str, scale)
    return self.font:getWidth(str) * (scale or 1)
end

function UI:centred(str, cx, y, colour, scale)
    self:text(str, cx - self:textWidth(str, scale) / 2, y, colour, scale)
end

function UI:shadowed(str, cx, y, colour, scale, offset)
    offset = offset or 1
    self:centred(str, cx + offset, y + offset, { 0, 0, 0 }, scale)
    self:centred(str, cx, y, colour, scale)
end

---------------------------------------------------------------------------
-- State helpers

function UI:busy()
    return #self.queue > 0 or self.afterReveal ~= nil or self.revealing ~= nil
end

function UI:blinkOn(rate)
    return (self.time * (rate or 2)) % 1 < 0.5
end

-- How to add money, for whichever input the player is using.
function UI:addMoneyHint()
    if not self.usingTouch then return "LISÄÄ RAHAA: PAINA K" end
    if self.L.buttons.coin then return "LISÄÄ RAHAA: NAPAUTA +5 MK" end
    return "LISÄÄ RAHAA: NAPAUTA RAHAA"
end

function UI:flashMessage(text, colour, seconds)
    self.flash = { text = text, colour = colour, untilTime = self.time + (seconds or 2) }
end

---------------------------------------------------------------------------
-- Actions

function UI:insertCoin()
    local event = self.game:insertCoin()
    self.displayCredits = self.displayCredits + event.amount
    self.sound:play("coin")
end

function UI:startReveal(indices, onDone)
    for _, i in ipairs(indices) do
        self.slots[i].face = false
        self.slots[i].flip = 0
        table.insert(self.queue, i)
    end
    self.queueTimer = DEAL_INTERVAL * 0.6
    self.onRevealDone = onDone
end

function UI:deal()
    local event = self.game:deal()
    if not event then
        self:flashMessage(self:addMoneyHint(), C.lightRed, 2)
        self.sound:play("error")
        return
    end
    self.cardArea = "hand"
    self.winBlink, self.preview, self.flash = nil, nil, nil
    self.displayWin = 0
    self:startReveal(event.replaced, function()
        self.preview = poker.evaluate(self.game.hand)
    end)
end

function UI:drawFromDeck()
    local event = self.game:draw()
    if not event then return end
    self.preview = nil
    self:startReveal(event.replaced, function()
        if event.win > 0 then
            self.winBlink = event.handId
            self.displayWin = event.win
            local big = poker.entry(event.handId).multiplier >= 8
            self.sound:play(big and "bigwin" or "win")
        end
    end)
end

function UI:startDouble()
    if not self.game:startDouble() then return end
    self.cardArea = "double"
    self.doubleFace = false
    self.winBlink = nil
    self.flash = nil
    self.doubleStartedAt = self.time
    self.sound:play("doubleStart")
end

function UI:guess(choice)
    local event = self.game:guess(choice)
    if not event then return end
    self.revealing = { timer = REVEAL_DELAY, event = event }
    self.sound:play("suspense")
end

function UI:finishGuess()
    local event = self.revealing.event
    self.revealing = nil
    self.doubleCard = event.card
    self.doubleFace = true
    self.doubleFlip = FLIP_TIME
    if event.won then
        self.displayWin = event.win
        self.sound:play("doublewin")
    else
        self.displayWin = 0
        self:flashMessage("TUPLAUS HÄVISI", C.lightRed, 2.5)
        self.sound:play("lose")
    end
end

function UI:collect()
    local event = self.game:collect()
    if not event then return end
    self.winBlink = nil
    if event.amount > 0 then
        self.counting = {
            remaining = event.amount,
            step = math.max(5, math.ceil(event.amount / 60)),
            timer = 0,
        }
        self.displayWin = event.amount
        self.displayCredits = self.game.credits - event.amount
    end
end

function UI:finishCounting()
    self.counting = nil
    self.displayWin = 0
    self.displayCredits = self.game.credits
end

-- Physical buttons: "left", 1..5, "right". What they do depends on the state.
function UI:press(id)
    self.pressed[id] = PRESS_TIME
    local state = self.game.state
    if id == "left" then
        if state == "ready" then
            if self.game:changeBet() then self.sound:play("bet") end
        elseif state == "won" then
            self:startDouble()
        end
    elseif id == "right" then
        if state == "ready" then
            self:deal()
        elseif state == "hold" then
            self:drawFromDeck()
        else
            self:collect()
        end
    elseif state == "hold" then
        local event = self.game:toggleHold(id)
        if event then self.sound:play(event.held and "hold" or "release") end
    elseif state == "double" and (id == 2 or id == 4) then
        self:guess(id == 2 and "small" or "big")
    end
end

-- Any button finishes a running win count first, then acts.
function UI:pressWhenFree(id)
    if self.counting then self:finishCounting() end
    if self:busy() then return end
    self:press(id)
end

function UI:keypressed(key)
    if key == "k" then
        self:insertCoin()
        return
    end
    local state = self.game.state
    if key == "tab" or key == "p" or key == "t" then
        self:pressWhenFree("left")
    elseif key == "space" or key == "return" or key == "kpenter" then
        self:pressWhenFree("right")
    elseif key == "v" and (state == "won" or state == "double") then
        self:pressWhenFree("right")
    elseif key == "left" and state == "double" then
        self:pressWhenFree(2)
    elseif key == "right" and state == "double" then
        self:pressWhenFree(4)
    else
        local slot = tonumber(key)
        if slot and slot >= 1 and slot <= 5 then
            self:pressWhenFree(slot)
        end
    end
end

local function hit(rect, x, y)
    return x >= rect.x and x < rect.x + rect.w and y >= rect.y and y < rect.y + rect.h
end

-- x, y are in virtual canvas pixels.
function UI:clicked(x, y)
    for _, button in ipairs(self:buttons()) do
        if hit(button, x, y) then
            if button.id == "coin" then
                self.pressed.coin = PRESS_TIME
                self:insertCoin()
            else
                self:pressWhenFree(button.id)
            end
            return
        end
    end
    -- Tapping the RAHAA counter adds a coin too, for touch screens without K.
    if hit(self.L.counters[3], x, y) then
        self:insertCoin()
        return
    end
    if self.game.state == "hold" then
        for i = 1, 5 do
            local card = { x = self.L.cardX[i], y = self.L.cardY, w = Sprites.CARD_W, h = Sprites.CARD_H }
            if hit(card, x, y) then
                self:pressWhenFree(i)
                return
            end
        end
    end
end

---------------------------------------------------------------------------
-- Update

function UI:update(dt)
    self.time = self.time + dt

    for _, slot in ipairs(self.slots) do
        slot.flip = math.max(0, slot.flip - dt)
    end
    self.doubleFlip = math.max(0, self.doubleFlip - dt)

    -- The tuplaus music plays while the machine waits for PIENI or ISO,
    -- starting just after the double-up jingle.
    local waitingForGuess = self.game.state == "double"
        and self.time - (self.doubleStartedAt or 0) > 0.15
    self.sound:setMusic(waitingForGuess)
    for id, t in pairs(self.pressed) do
        self.pressed[id] = t > dt and t - dt or nil
    end

    if #self.queue > 0 then
        self.queueTimer = self.queueTimer + dt
        if self.queueTimer >= DEAL_INTERVAL then
            self.queueTimer = 0
            local i = table.remove(self.queue, 1)
            self.slots[i].face = true
            self.slots[i].flip = FLIP_TIME
            self.sound:play("click")
            if #self.queue == 0 then
                self.afterReveal = { timer = FLIP_TIME, callback = self.onRevealDone }
            end
        end
    end

    if self.afterReveal then
        self.afterReveal.timer = self.afterReveal.timer - dt
        if self.afterReveal.timer <= 0 then
            local callback = self.afterReveal.callback
            self.afterReveal = nil
            if callback then callback() end
        end
    end

    if self.revealing then
        self.revealing.timer = self.revealing.timer - dt
        if self.revealing.timer <= 0 then self:finishGuess() end
    end

    if self.counting then
        local count = self.counting
        count.timer = count.timer + dt
        local moved = false
        while count.timer >= TICK_INTERVAL and count.remaining > 0 do
            count.timer = count.timer - TICK_INTERVAL
            local amount = math.min(count.step, count.remaining)
            count.remaining = count.remaining - amount
            self.displayWin = self.displayWin - amount
            self.displayCredits = self.displayCredits + amount
            moved = true
        end
        if moved then self.sound:play("tick") end
        if count.remaining <= 0 then self:finishCounting() end
    else
        self.displayCredits = self.game.credits
    end

    self.marqueeX = self.marqueeX - 40 * dt
    if self.marqueeX < -self:textWidth(MARQUEE) then
        self.marqueeX = self.marqueeX + self:textWidth(MARQUEE)
    end
end

---------------------------------------------------------------------------
-- Drawing

function UI:render()
    love.graphics.setFont(self.font)
    love.graphics.setColor(C.screen)
    love.graphics.rectangle("fill", 0, 0, self.L.w, self.L.screenH)

    self:drawTitle()
    self:drawPaytable()
    self:drawCards()
    self:drawHoldLabels()
    self:drawMessage()
    self:drawCounters()
    self:drawBottomStrip()
    self:drawScreenCorners()
    self:drawPanel()
end

function UI:drawTitle()
    local cx, y = self.L.w / 2, self.L.titleY
    self:centred("KULTAPOKERI", cx + 2, y + 2, C.red, 2)
    self:centred("KULTAPOKERI", cx, y, C.yellow, 2)
end

function UI:drawBox(x, y, w, h)
    love.graphics.setColor(C.box)
    love.graphics.rectangle("fill", x, y, w, h)
    love.graphics.setColor(C.boxEdge)
    love.graphics.rectangle("fill", x, y, w, 1)
    love.graphics.rectangle("fill", x, y + h - 1, w, 1)
    love.graphics.rectangle("fill", x, y, 1, h)
    love.graphics.rectangle("fill", x + w - 1, y, 1, h)
end

function UI:drawPaytable()
    local pay = self.L.pay
    local PAY_X, PAY_Y, PAY_W, ROW_H = pay.x, pay.y, pay.w, pay.rowH
    local height = #poker.PAYTABLE * ROW_H + 6
    self:drawBox(PAY_X, PAY_Y, PAY_W, height)
    local bet = self.game:bet()
    for i, entry in ipairs(poker.PAYTABLE) do
        local y = PAY_Y + 3 + (i - 1) * ROW_H
        local amount = money(entry.multiplier * bet)
        local nameColour, amountColour = C.yellow, C.white
        if entry.id == self.winBlink then
            if self:blinkOn(3) then
                love.graphics.setColor(C.red)
                love.graphics.rectangle("fill", PAY_X + 2, y, PAY_W - 4, ROW_H)
                nameColour, amountColour = C.white, C.yellow
            end
        elseif entry.id == self.preview then
            love.graphics.setColor(C.boxEdge)
            love.graphics.rectangle("fill", PAY_X + 2, y, PAY_W - 4, ROW_H)
            nameColour, amountColour = C.white, C.white
        end
        local nameX = PAY_X + 8
        local amountX = PAY_X + PAY_W - 8 - self:textWidth(amount)
        self:text(entry.name, nameX, y + 1, nameColour)
        self:text(amount, amountX, y + 1, amountColour)
        love.graphics.setColor(C.grey)
        for dotX = nameX + self:textWidth(entry.name) + 4, amountX - 4, 4 do
            love.graphics.rectangle("fill", dotX, y + 7, 1, 1)
        end
    end
end

function UI:drawCardImage(card, faceUp, flip, x, y)
    local W = Sprites.CARD_W
    local image = (faceUp and card) and self.sprites.cards[Sprites.key(card)] or self.sprites.back
    local scaleX = 1
    if flip > 0 then
        local progress = 1 - flip / FLIP_TIME
        if progress < 0.5 then
            image = self.sprites.back
            scaleX = 1 - progress * 2
        else
            scaleX = progress * 2 - 1
        end
    else
        love.graphics.setColor(C.shadow)
        love.graphics.rectangle("fill", x + 2, y + 2, W, Sprites.CARD_H)
    end
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(image, x + W / 2, y, 0, scaleX, 1, W / 2, 0)
end

function UI:drawCards()
    if self.cardArea == "double" then
        self:drawDoubleArea()
        return
    end
    for i = 1, 5 do
        local slot = self.slots[i]
        self:drawCardImage(self.game.hand[i], slot.face, slot.flip, self.L.cardX[i], self.L.cardY)
    end
end

function UI:drawDoubleArea()
    local cardY = self.L.cardY
    local function choiceBox(i, label, range)
        local x = self.L.cardX[i]
        self:drawBox(x, cardY + 14, Sprites.CARD_W, 42)
        self:centred(label, x + Sprites.CARD_W / 2, cardY + 22, C.yellow)
        self:centred(range, x + Sprites.CARD_W / 2, cardY + 36, C.white)
    end
    choiceBox(2, "PIENI", "A - 6")
    choiceBox(4, "ISO", "8 - K")
    self:drawCardImage(self.doubleCard, self.doubleFace, self.doubleFlip, self.L.cardX[3], cardY)
end

function UI:drawHoldLabels()
    if self.cardArea ~= "hand" or self.game.state ~= "hold" then return end
    for i = 1, 5 do
        if self.game.held[i] then
            local x, y = self.L.cardX[i], self.L.holdLabelY
            love.graphics.setColor(C.red)
            love.graphics.rectangle("fill", x, y, Sprites.CARD_W, 10)
            self:centred("LUKITTU", x + Sprites.CARD_W / 2, y + 1, C.white)
        end
    end
end

function UI:currentMessage()
    if self.flash and self.time < self.flash.untilTime then
        return self.flash.text, self.flash.colour, false
    end
    local game = self.game
    if self:busy() then
        return "", C.white, false
    elseif self.counting then
        return "VOITTO MAKSETAAN", C.yellow, false
    elseif game.state == "ready" then
        if game.credits < game:bet() then
            return self:addMoneyHint(), C.lightRed, true
        end
        return "VALITSE PANOS JA PAINA JAKO", C.white, false
    elseif game.state == "hold" then
        return "LUKITSE KORTIT JA PAINA JAKO", C.white, false
    elseif game.state == "won" then
        if game:canDouble() then
            return "VOITTO " .. money(game.win) .. " MK - TUPLAA VAI VOITOT?", C.yellow, false
        end
        return "VOITTO " .. money(game.win) .. " MK", C.yellow, false
    elseif game.state == "double" then
        return "PIENI VAI ISO?", C.cyan, true
    end
    return "", C.white, false
end

function UI:drawMessage()
    local text, colour, blinks = self:currentMessage()
    if blinks and not self:blinkOn(1.5) then return end
    self:shadowed(text, self.L.w / 2, self.L.messageY, colour)
end

function UI:drawCounters()
    local counters = {
        { "PANOS", self.game:bet() },
        { "VOITTO", self.displayWin },
        { "RAHAA", self.displayCredits },
    }
    for i, counter in ipairs(counters) do
        local box = self.L.counters[i]
        local cx = box.x + box.w / 2
        self:drawBox(box.x, box.y, box.w, box.h)
        self:centred(counter[1], cx, box.y + 3, C.cyan)
        self:shadowed(money(counter[2]), cx, box.y + 16, C.yellow, 2)
    end
end

function UI:drawBottomStrip()
    if self.cardArea == "double" then
        local history = self.game.doubleHistory
        local shown = #history - (self.revealing and 1 or 0)
        if shown <= 0 then return end
        local y = self.L.bottomY
        self:text("EDELLISET:", self.L.historyLabelX, y + 9, C.cyan)
        for i = 1, shown do
            local image = self.sprites.minis[Sprites.key(history[i])]
            love.graphics.setColor(1, 1, 1)
            love.graphics.draw(image, self.L.historyX + (i - 1) * 21, y + 2)
        end
        return
    end
    local y = self.L.bottomY
    love.graphics.setScissor(6, y, self.L.w - 12, 30)
    local width = self:textWidth(MARQUEE)
    local x = math.floor(self.marqueeX)
    while x < self.L.w do
        self:text(MARQUEE, x, y + 12, C.yellow)
        x = x + width
    end
    love.graphics.setScissor()
end

-- Rounded black corners make the screen look like a CRT tube.
function UI:drawScreenCorners()
    local radius = 9
    local W, H = self.L.w, self.L.screenH
    love.graphics.setColor(0, 0, 0)
    for row = 0, radius - 1 do
        local dy = radius - row - 0.5
        local inset = radius - math.floor(math.sqrt(radius * radius - dy * dy) + 0.5)
        if inset > 0 then
            love.graphics.rectangle("fill", 0, row, inset, 1)
            love.graphics.rectangle("fill", W - inset, row, inset, 1)
            love.graphics.rectangle("fill", 0, H - 1 - row, inset, 1)
            love.graphics.rectangle("fill", W - inset, H - 1 - row, inset, 1)
        end
    end
end

function UI:buttons()
    local game, state = self.game, self.game.state
    local free = not self:busy()
    local list = {}

    local function place(button)
        local rect = self.L.buttons[button.id]
        button.x, button.y, button.w, button.h = rect.x, rect.y, rect.w, rect.h
        return button
    end

    local left = place({ id = "left", hint = "TAB" })
    if state == "won" then
        left.label, left.colour, left.lit = "TUPLAA", BUTTON.red, game:canDouble()
    else
        left.label, left.colour, left.lit = "PANOS", BUTTON.blue, state == "ready"
    end
    table.insert(list, left)

    for i = 1, 5 do
        local button = place({ id = i, hint = tostring(i) })
        if state == "double" then
            if i == 2 or i == 4 then
                button.label, button.colour, button.lit = i == 2 and "PIENI" or "ISO", BUTTON.orange, true
            else
                button.label, button.colour, button.lit = "", BUTTON.white, false
            end
        else
            button.label, button.colour, button.lit = "LUKITSE", BUTTON.white, state == "hold"
        end
        table.insert(list, button)
    end

    local right = place({ id = "right", hint = "SPACE" })
    if state == "won" or state == "double" then
        right.label, right.colour, right.lit = "VOITOT", BUTTON.yellow, true
    else
        right.label, right.colour, right.lit = "JAKO", BUTTON.green, state == "hold" or game:canDeal()
    end
    table.insert(list, right)

    for _, button in ipairs(list) do
        button.lit = button.lit and free
    end
    -- Adding money works at any time, so the coin button is always lit.
    if self.L.buttons.coin then
        table.insert(list, place({ id = "coin", hint = "K", label = "+5 MK", colour = BUTTON.gold, lit = true }))
    end
    return list
end

function UI:drawPanel()
    local top, W, H = self.L.screenH, self.L.w, self.L.h
    love.graphics.setColor(0.05, 0.05, 0.06)
    love.graphics.rectangle("fill", 0, top, W, H - top)
    love.graphics.setColor(0.17, 0.17, 0.19)
    love.graphics.rectangle("fill", 0, top + 2, W, H - top - 2)
    love.graphics.setColor(0.30, 0.30, 0.34)
    love.graphics.rectangle("fill", 0, top + 2, W, 1)

    for _, button in ipairs(self:buttons()) do
        self:drawButton(button)
    end
end

function UI:drawButton(button)
    local pressed = self.pressed[button.id] ~= nil
    local y = button.y + (pressed and 1 or 0)
    local x, w, h = button.x, button.w, button.h - 1
    local body = button.lit and button.colour or dim(button.colour, 0.38)

    love.graphics.setColor(0, 0, 0)
    love.graphics.rectangle("fill", x, button.y + 1, w, button.h)
    love.graphics.setColor(body)
    love.graphics.rectangle("fill", x, y, w, h)
    if not pressed then
        love.graphics.setColor(1, 1, 1, button.lit and 0.55 or 0.15)
        love.graphics.rectangle("fill", x, y, w, 1)
        love.graphics.rectangle("fill", x, y, 1, h)
    end
    love.graphics.setColor(0, 0, 0, 0.35)
    love.graphics.rectangle("fill", x, y + h - 2, w, 2)

    local labelColour = button.lit and { 0.05, 0.05, 0.05 } or { 0, 0, 0, 0.55 }
    -- Big touch buttons get double-size labels when the text fits.
    local scale = (h >= 30 and self:textWidth(button.label, 2) <= w - 8) and 2 or 1
    self:centred(button.label, x + w / 2, y + math.floor((h - 8 * scale) / 2), labelColour, scale)
    -- Key hints mean nothing on a touch screen.
    if self.L.hints and not self.usingTouch then
        self:centred(button.hint, x + w / 2, self.L.hintY, { 0.45, 0.45, 0.50 })
    end
end

return UI

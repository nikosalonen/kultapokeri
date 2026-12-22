-- Runs the machine: turns buttons and keys into game actions, starts the card
-- movements and sounds, and decides what the screen and the lamps show.
-- Drawing is in src/screen.lua (the picture) and src/cabinet.lua (the rest).

local poker = require("src.poker")
local Dealer = require("src.dealer")
local Picture = require("src.picture")
local Screen = require("src.screen")
local Cabinet = require("src.cabinet")
local Machines = require("src.machines")
local Settings = require("src.settings")

local UI = {}
UI.__index = UI

local PRESS_TIME = 0.12
local LAMP_BLINK = 0.6           -- seconds each of PIENI and SUURI is lit
local CONGRATULATION_TIME = 3.1  -- as long as the "bigwin" sound
local PAYOUT_INTERVAL = 0.09
local PAYOUT_LOCK = 0.6          -- a second press on VOITONMAKSU must not pay out at once
local ATTRACT_DELAY = 25         -- seconds without input before example hands
local ATTRACT_HAND_TIME = 3

local CONGRATULATIONS = { "MESTARITUPLAUS", "ONNEKAS ARVAUS", "KYLMÄT HERMOT", "USKOMATONTA", "LUOVUTAN" }

local function cards(text)
    local ranks, hand = { J = 11, Q = 12, K = 13, A = 14 }, {}
    for token in text:gmatch("%S+") do
        local rank, suit = token:match("^(%w-)([hdcs])$")
        table.insert(hand, token == "JO" and { joker = true } or { rank = ranks[rank] or tonumber(rank), suit = suit })
    end
    return hand
end

-- One example for each pay table row, best first.
local EXAMPLE_HANDS = {
    cards("Kh Ks JO Kd Kc"), cards("9s 10s Js Qs Ks"), cards("8h 8s 3d 8d 8c"), cards("Qh Qs 5d 5c Qd"),
    cards("2d 6d 9d Jd Ad"), cards("5c 6h 7s 8d 9c"), cards("Jh Js 4d Jc 9s"), cards("10h 10c 6s 6d As"),
}

-- settings: the player's settings (src/settings.lua). Both machines share them.
function UI.new(game, sprites, sound, font, wideFont, layout, settings)
    local self = setmetatable({}, UI)
    self.L, self.settings = layout, settings
    self.game, self.sound = game, sound
    self.screen = Screen.new(game.machine, sprites, font, wideFont)
    self.cabinet = Cabinet.new(game.machine, sprites, font)
    self.dealer = Dealer.new(function(event)
        if not self.attract then self.sound:play(event) end
    end)
    self.time = 0
    self.lastInput = 0
    self.payoutLockedUntil = 0
    self.doubles = 0   -- how many times the current win has been doubled
    -- A win that is already in VOITOT but not shown yet, because the cards
    -- that decide it are still moving.
    self.hiddenWin = 0
    self.extraJokerSign = game:hasExtraJoker()
    self.pressed = {}
    self.payTableVisible = true
    self.usingTouch = false
    return self
end

function UI:setLayout(layout)
    self.L = layout
end

---------------------------------------------------------------------------
-- Actions. Each one asks the game first; the cards then act out the result.

function UI:insertCoin(value)
    self.game:insertCoin(value)
    self.sound:play("coin")
end

function UI:deal()
    if not self.game:deal() then
        self.sound:play("error")
        return
    end
    self.doubles = 0
    self.highlight = nil
    self.payTableVisible = false
    self.dealer:deal(self.game.hand, function()
        self.payTableVisible = true
        self.highlight = poker.evaluate(self.game.hand)
    end)
end

function UI:drawFromDeck()
    local game = self.game
    local event = game:draw()
    if not event then return end

    local suspense = false
    if #event.replaced > 0 then
        local others = {}
        for i = 1, 5 do
            if i ~= event.replaced[#event.replaced] then table.insert(others, game.hand[i]) end
        end
        suspense = poker.lastCardMatters(others, game.roundJokers)
    end

    self.highlight = nil
    self.payTableVisible = false
    self.showHeld = true
    self.hiddenWin = event.collected and event.win or 0
    self.dealer:replace(game.hand, event.replaced, function()
        self.showHeld = false
        self.hiddenWin = 0
        self.payTableVisible = true
        self.highlight = event.handId
        if event.win > 0 then
            self.sound:play(event.collected and "bigwin" or "win")
        end
        if event.extraJoker then self.sound:play("joker") end
        if event.collected then self:countUp(event.win) end
    end, { suspense = suspense })
end

function UI:startDouble()
    if not self.game:startDouble() then return end
    self.doubles = self.doubles + 1
    self.highlight = nil
    self.payTableVisible = false
    self.dealer:startDouble()
end

function UI:guess(choice)
    local stake = self.game.win * 2
    local event = self.game:guess(choice)
    if not event then return end
    self.guessedStake = stake
    self.hiddenWin = event.collected and event.win or 0
    self.dealer:revealDouble(event.card, function()
        self.guessedStake = nil
        self.hiddenWin = 0
        if event.result == "lose" then
            self.sound:play("lose")
            self.payTableVisible = true
        elseif event.result == "keep" then
            self.sound:play("keep")
            self:countUp(event.win, "PUNAINEN 7")
        elseif event.collected then
            self.sound:play("bigwin")
            self.congratulation = { startedAt = self.time, amount = event.win }
        else
            self.sound:play("doublewin")
        end
    end)
end

function UI:collect()
    local event = self.game:collect()
    if event then self:countUp(event.amount) end
end

-- Shows a collected win moving to VOITOT, in at most a hundred steps. note is
-- shown next to it.
function UI:countUp(amount, note)
    local step = self.game.machine.countStep
    step = step * math.ceil(amount / (step * 100))
    self.counting = {
        kind = "collect", remaining = amount, step = step, timer = 0, sound = "tick", note = note,
        interval = math.max(0.02, math.min(0.08, 1.4 / math.ceil(amount / step))),
    }
end

function UI:payOut()
    if self.time < self.payoutLockedUntil then return end
    local event = self.game:payOut()
    if not event then return end
    local coin = self.game.machine.payoutCoin
    local coins = math.ceil(event.amount / coin)
    self.counting = {
        kind = "payout", remaining = event.amount, timer = 0, sound = "payout",
        step = coin * math.ceil(coins / 25), interval = PAYOUT_INTERVAL,
    }
end

function UI:finishCounting()
    if self.counting.kind == "collect" then
        self.payoutLockedUntil = self.time + PAYOUT_LOCK
    end
    self.counting = nil
    self.payTableVisible = true
end

function UI:finishCongratulation()
    local amount = self.congratulation.amount
    self.congratulation = nil
    self:countUp(amount)
end

---------------------------------------------------------------------------
-- Input

-- ids: 1-5 (VALITSE), tuplaus, pieni, suuri, panos, voitonmaksu, jako, coinSmall,
-- coinBig, settings
function UI:press(id)
    self.pressed[id] = PRESS_TIME
    self.lastInput = self.time
    self.sound:play("click")
    if self.attract then self:stopAttract() end
    if id == "settings" or self.settings.isOpen then
        self:pressInSettings(id)
        return
    end

    if id == "coinSmall" or id == "coinBig" then
        self:insertCoin(self.game.machine.coins[id == "coinSmall" and "small" or "big"])
        return
    end
    -- Any button finishes a running count. VOITONMAKSU stops there, so that
    -- an extra press does not pay the winnings out.
    if self.counting then
        self:finishCounting()
        if id == "voitonmaksu" then return end
    end
    if self.congratulation then
        self:finishCongratulation()
        return
    end

    local state = self.game.state
    local isHold = type(id) == "number"
    if self.dealer:busy() then
        -- A card can be held as soon as it shows its face. Any other button
        -- speeds up the dealing.
        local slot = isHold and state == "hold" and self.dealer.slots[id]
        if not slot or slot.back then
            self.dealer:hurry()
            return
        end
    end

    if isHold then
        local event = self.game:toggleHold(id)
        if event then self.sound:play(event.held and "hold" or "release") end
    elseif id == "jako" then
        if state == "hold" then self:drawFromDeck() elseif state == "ready" then self:deal() end
    elseif id == "panos" then
        local event = self.game:changeBet()
        if event then
            self.highlight = nil
            self.sound:play("bet" .. event.bet)
        end
    elseif id == "tuplaus" then
        self:startDouble()
    elseif id == "voitonmaksu" then
        if state == "won" then self:collect() else self:payOut() end
    elseif id == "pieni" or id == "suuri" then
        self:guess(id == "pieni" and "small" or "big")
    end
end

-- VALITSE 1-4 change the settings. Any other button closes the panel and does
-- nothing else. The game goes on behind it.
function UI:pressInSettings(id)
    local row = Settings.ROWS[id]
    if row then
        self.settings:toggle(row.key)
    else
        self.settings.isOpen = not self.settings.isOpen
    end
end

-- Key H, a shortcut past the panel. It clicks like a button.
function UI:toggleCabinet()
    self.lastInput = self.time
    self.sound:play("click")
    self.settings:toggle("cabinet")
end

local KEYS = {
    j = "coinSmall", k = "coinBig", a = "settings",
    p = "panos", t = "tuplaus", v = "voitonmaksu",
    left = "pieni", right = "suuri",
}

function UI:keypressed(key)
    self.usingTouch = false
    local state = self.game.state
    local slot = tonumber(key)
    if key == "space" or key == "return" or key == "kpenter" then
        self:press(state == "won" and "voitonmaksu" or "jako")
    elseif key == "tab" then
        self:press(state == "won" and "tuplaus" or "panos")
    elseif KEYS[key] then
        self:press(KEYS[key])
    elseif slot and slot >= 1 and slot <= 5 then
        self:press(slot)
    end
end

local function hit(rect, x, y)
    return x >= rect.x and x < rect.x + rect.w and y >= rect.y and y < rect.y + rect.h
end

-- x, y are in virtual canvas pixels.
function UI:clicked(x, y)
    for id, rect in pairs(self.L.buttons) do
        if hit(rect, x, y) then
            self:press(id)
            return
        end
    end
    -- The original has no touch screen, but tapping the picture is handy.
    if self.settings.isOpen then
        for index in ipairs(Settings.ROWS) do
            local row = Picture.settingsRow(index)
            if hit(row, x - self.L.picture.x, y - self.L.picture.y) then
                self:press(index)
                return
            end
        end
    elseif self.game.state == "hold" then
        for slot = 1, 5 do
            local card = {
                x = self.L.picture.x + Picture.cardX(slot), y = self.L.picture.y + Picture.CARD_Y,
                w = Picture.CARD_W, h = Picture.CARD_H,
            }
            if hit(card, x, y) then
                self:press(slot)
                return
            end
        end
    end
end

---------------------------------------------------------------------------
-- Update

function UI:update(dt)
    self.time = self.time + dt
    for id, t in pairs(self.pressed) do
        self.pressed[id] = t > dt and t - dt or nil
    end

    self.dealer:update(dt)
    -- The sign must not give the result away while the cards are moving.
    if not self.dealer:busy() then self.extraJokerSign = self.game:hasExtraJoker() end
    self:updateCounting(dt)
    if self.congratulation and self.time - self.congratulation.startedAt > CONGRATULATION_TIME then
        self:finishCongratulation()
    end
    self:updateAttract()
    self:updateMusic()
end

-- One tune plays while a win waits, another while the machine waits for PIENI
-- or SUURI. Both get faster with every double.
function UI:updateMusic()
    local tune, level = nil, 1
    if not self.dealer:busy() then
        if self.game.state == "won" then
            tune, level = "waiting", self.doubles + 1
        elseif self.game.state == "double" then
            tune, level = "tuplaus", self.doubles
        end
    end
    self.sound:setMusic(tune, level)
end

function UI:updateCounting(dt)
    local count = self.counting
    if not count then return end
    count.timer = count.timer + dt
    local moved = false
    while count.timer >= count.interval and count.remaining > 0 do
        count.timer = count.timer - count.interval
        count.remaining = math.max(0, count.remaining - count.step)
        moved = true
    end
    if moved then self.sound:play(count.sound) end
    if count.remaining <= 0 then self:finishCounting() end
end

-- When nobody plays, the machine deals example hands and shows what they pay.
function UI:updateAttract()
    if self.attract then
        if not self.dealer:busy() and self.time > self.attract.nextAt then self:dealExample() end
    elseif self.game.state == "ready" and not self.settings.isOpen
        and not self.counting and not self.congratulation
        and not self.dealer:busy() and self.time - self.lastInput > ATTRACT_DELAY then
        self.attract = { index = 0, nextAt = 0 }
        self:dealExample()
    end
end

function UI:dealExample()
    local attract = self.attract
    local paytable = self.game.machine.paytable
    attract.index = attract.index % #EXAMPLE_HANDS + 1
    -- Viitoset cannot be made at the bets that have no joker.
    if not paytable[attract.index].pays[self.game.bet] then attract.index = attract.index + 1 end
    self.highlight = nil
    self.payTableVisible = false
    self.dealer:deal(EXAMPLE_HANDS[attract.index], function()
        self.payTableVisible = true
        self.highlight = paytable[attract.index].id
        attract.nextAt = self.time + ATTRACT_HAND_TIME
    end, { noShuffle = true })
end

function UI:stopAttract()
    self.attract = nil
    self.highlight = nil
    self.payTableVisible = true
    self.dealer:clear()
end

---------------------------------------------------------------------------
-- What the screen and the lamps show

function UI:strip()
    local game, count = self.game, self.counting
    if self.congratulation then
        return { left = "VOITIT", amount = self.congratulation.amount }
    elseif count then
        return { left = count.kind == "collect" and "VOITIT" or "MAKSU", amount = count.remaining, right = count.note }
    elseif game.state == "double" or self.guessedStake then
        local waiting = not self.dealer:busy()
        return { left = "TUPLAUS", amount = self.guessedStake or game.win * 2, right = waiting and "PIENI/SUURI" or nil }
    elseif self.dealer:busy() then
        return {}   -- do not give the result away while the cards are moving
    elseif game.state == "won" then
        return { left = "VOITIT", amount = game.win, right = "TUPLAATKO" }
    elseif game.state == "ready" and not game:canDeal() and self.time % 1 < 0.6 then
        return { message = game:money() > 0 and "PIENENNÄ PANOSTA" or "PUDOTA RAHAA" }
    end
    return {}
end

function UI:view()
    local game, count = self.game, self.counting
    local voitot = game.voitot - self.hiddenWin
    if count then
        voitot = voitot + (count.kind == "collect" and -count.remaining or count.remaining)
    elseif self.congratulation then
        voitot = voitot - self.congratulation.amount
    end

    local congratulation = nil
    if self.congratulation then
        local shown = math.floor((self.time - self.congratulation.startedAt) / (CONGRATULATION_TIME / 3))
        congratulation = CONGRATULATIONS[(self.congratulation.amount + shown) % #CONGRATULATIONS + 1]
    end

    return {
        time = self.time,
        pelit = game.pelit, voitot = voitot, bet = game.bet,
        payTableVisible = self.payTableVisible,
        highlight = self.highlight,
        extraJoker = self.extraJokerSign,
        dealer = self.dealer,
        held = (game.state == "hold" or self.showHeld) and game.held or nil,
        strip = self:strip(),
        congratulation = congratulation,
        settings = self.settings.isOpen and self.settings or nil,
    }
end

local LABELS = {
    tuplaus = { lines = { "TUPLAUS" }, colour = "red", hint = "T" },
    pieni = { lines = { "PIENI", "1-6" }, colour = "red", hint = "<" },
    suuri = { lines = { "SUURI", "8-13" }, colour = "red", hint = ">" },
    panos = { lines = { "PANOS" }, colour = "blue", hint = "P" },
    voitonmaksu = { lines = { "VOITON-", "MAKSU" }, colour = "yellow", hint = "V" },
    jako = { lines = { "JAKO" }, colour = "green", hint = "SPACE" },
    coinSmall = { colour = "green" },
    coinBig = { colour = "green" },
    settings = { colour = "grey" },
}
for slot = 1, 5 do
    LABELS[slot] = { lines = { "VALITSE", tostring(slot) }, colour = "red" }
end

function UI:lit(id)
    if self.settings.isOpen then return Settings.ROWS[id] ~= nil end
    if id == "settings" then return false end   -- it has no lamp
    if id == "coinSmall" or id == "coinBig" then
        return self.game:money() > 0 or self.time % 1 < 0.6
    end
    if self.dealer:busy() and not self.attract then return false end
    if self.counting or self.congratulation then return false end

    local game, state = self.game, self.game.state
    if type(id) == "number" then
        return state == "hold"
    elseif id == "jako" then
        return state == "hold" or game:canDeal()
    elseif id == "panos" then
        return state == "ready"
    elseif id == "voitonmaksu" then
        return state == "won" and self.time % 0.8 < 0.5 or game:canPayOut()
    elseif id == "tuplaus" then
        return state == "won" and self.time % 0.8 < 0.5
    end
    -- PIENI and SUURI take turns.
    local pieniTurn = self.time % (2 * LAMP_BLINK) < LAMP_BLINK
    return state == "double" and pieniTurn == (id == "pieni")
end

function UI:buttonLines(id)
    local machine = self.game.machine
    if id == "coinSmall" then return { "PUDOTA", Machines.roundSum(machine, machine.coins.small) } end
    if id == "coinBig" then return { "PUDOTA", Machines.roundSum(machine, machine.coins.big) } end
    if id == "settings" then
        return self.L.buttons.settings.w >= 56 and { "ASETUKSET" } or { "ASE-", "TUKSET" }
    end
    return LABELS[id].lines
end

function UI:buttonList()
    local list = {}
    for id, rect in pairs(self.L.buttons) do
        local label, lines = LABELS[id], self:buttonLines(id)
        table.insert(list, {
            id = id, x = rect.x, y = rect.y, w = rect.w, h = rect.h,
            -- A low button has room for one line only.
            lines = #lines * 10 <= rect.h and lines or { table.concat(lines, " ") },
            colour = label.colour, hint = label.hint,
            lit = self:lit(id), pressed = self.pressed[id] ~= nil,
        })
    end
    return list
end

function UI:render()
    self.cabinet:draw(self.L, self:buttonList(), not self.usingTouch)
    self.screen:draw(self:view(), self.L.picture.x, self.L.picture.y)
end

return UI

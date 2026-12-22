-- Plays the machine through its buttons, without drawing or sound.
local T = require("tests.lib")
local Game = require("src.game")
local Machines = require("src.machines")
local Layout = require("src.layout")
local Picture = require("src.picture")
local Settings = require("src.settings")
local UI = require("src.ui")
local test, eq, truthy, hand = T.test, T.eq, T.truthy, T.hand

local function newMachine(options, ...)
    local decks = { ... }
    options.machine = options.machine or Machines.kulta
    options.deckSource = function() return hand(table.remove(decks, 1)) end
    local game = Game.new(options)
    game.bet = options.bet or game.bet
    local sound = { played = {}, music = false }
    function sound:play(name) self.played[name] = (self.played[name] or 0) + 1 end
    function sound:setMusic(name, level) self.music, self.level = name, level end
    return UI.new(game, { suits = {} }, sound, nil, nil, Layout.fit(1120, 720),
        options.settings or Settings.new()), game, sound
end

local function newJokeri(options, ...)
    options.machine = Machines.jokeri
    return newMachine(options, ...)
end

local function run(ui, seconds)
    for _ = 1, seconds * 60 do ui:update(1 / 60) end
end

-- Deals and keeps all five cards.
local function dealAndKeep(ui)
    ui:press("jako"); run(ui, 5)
    for slot = 1, 5 do ui:press(slot) end
    ui:press("jako"); run(ui, 1)
end

local TWO_PAIR = "Ah Ad Kc Kd 9s"
local FULL_HOUSE = "Ah Ad Kc Kd Ks"
local NOTHING = "2c 5d 9h Ks 7c 3d 4h"

test("ui: pressing JAKO while cards move speeds them up and does not draw", function()
    local ui, game = newMachine({}, NOTHING)
    ui:press("jako"); run(ui, 0.2)
    ui:press("jako"); run(ui, 1)
    eq(ui.dealer:busy(), false, "dealt faster")
    eq(game.state, "hold", "still the first five cards")
    eq(game.pelit, 17, "one bet taken")
end)

test("ui: PANOS plays the beep of the new bet", function()
    local ui, game, sound = newMachine({ bet = 3 }, NOTHING)
    for _, bet in ipairs({ 4, 5, 1, 2, 3 }) do
        ui:press("panos")
        eq(game.bet, bet)
        eq(sound.played["bet" .. bet], 1, "beep of bet " .. bet)
    end
    ui:press("jako"); run(ui, 5); ui:press("panos")
    eq(sound.played.bet4, 1, "silent in the middle of a hand")
end)

test("ui: a card can be held as soon as it shows its face, not before", function()
    local ui, game = newMachine({}, NOTHING)
    ui:press("jako"); run(ui, 1.9)
    ui:press(5)
    eq(game.held[5], false, "still face down")
    while ui.dealer.slots[1].back do run(ui, 0.02) end
    ui:press(1)
    eq(game.held[1], true)
end)

test("ui: two quick presses on VOITONMAKSU collect the win and keep it", function()
    local ui, game = newMachine({ bet = 1 }, TWO_PAIR)
    dealAndKeep(ui)
    ui:press("voitonmaksu"); run(ui, 0.05)
    ui:press("voitonmaksu")
    ui:press("voitonmaksu")
    eq(game.voitot, 3, "not paid out")
    run(ui, 1)
    ui:press("voitonmaksu")
    eq(game.voitot, 0, "a later press pays out")
end)

test("ui: VOITOT counts up from the old amount to the new one", function()
    local ui, game = newMachine({ bet = 5, voitot = 7 }, FULL_HOUSE)
    dealAndKeep(ui)
    ui:press("voitonmaksu")
    eq(game.voitot, 57); eq(ui:view().voitot, 7, "starts at the old amount")
    run(ui, 0.7)
    local halfway = ui:view().voitot
    truthy(halfway > 7 and halfway < 57, "moving")
    run(ui, 2)
    eq(ui:view().voitot, 57)
end)

test("ui: a big win does not show before the cards are turned", function()
    local ui, game, sound = newMachine({ bet = 5 }, "Ah Ad Ac 5d 9s As 2c")
    ui:press("jako"); run(ui, 5)
    for slot = 1, 3 do ui:press(slot) end
    ui:press("jako"); run(ui, 1.5)
    eq(game.voitot, 75, "the game knows")
    eq(ui:view().voitot, 0, "the player does not"); eq(ui:strip().amount, nil)
    run(ui, 10)
    eq(ui:view().voitot, 75); eq(sound.played.bigwin, 1)
end)

test("ui: doubling to the top congratulates, then moves the win to VOITOT", function()
    local ui, game, sound = newMachine({ bet = 5 }, FULL_HOUSE, "2c")
    dealAndKeep(ui)
    eq(ui:strip().right, "TUPLAATKO")
    ui:press("tuplaus"); run(ui, 4)
    eq(ui:strip().amount, 100, "what is at stake"); eq(sound.music, "tuplaus")
    ui:press("pieni")
    eq(ui:view().voitot, 0, "hidden while the card turns")
    run(ui, 1)
    eq(sound.music, nil)
    truthy(ui:view().congratulation, "congratulation"); eq(ui:view().voitot, 0)
    run(ui, 6)
    eq(ui:view().congratulation, nil); eq(ui:view().voitot, 100)
    eq(game.state, "ready")
end)

test("ui: a lost double-up beeps and shows the pay table again", function()
    local ui, game, sound = newMachine({ bet = 1 }, TWO_PAIR, "7c")
    dealAndKeep(ui)
    ui:press("tuplaus"); run(ui, 4)
    ui:press("suuri"); run(ui, 1)
    eq(sound.played.lose, 1); eq(ui:view().payTableVisible, true)
    eq(game.state, "ready"); eq(ui:lit("jako"), true)
end)

test("ui: the music plays while the machine waits, faster after each double", function()
    local ui, _, sound = newMachine({ bet = 1 }, TWO_PAIR, "2c", "3c")
    dealAndKeep(ui)
    eq(sound.music, "waiting"); eq(sound.level, 1)
    for round = 1, 2 do
        ui:press("tuplaus"); run(ui, 0.5)
        eq(sound.music, nil, "quiet while the cards move")
        run(ui, 5)
        eq(sound.music, "tuplaus"); eq(sound.level, round)
        ui:press("pieni"); run(ui, 1)
        eq(sound.music, "waiting"); eq(sound.level, round + 1)
    end
    eq(sound.played.doublewin, 2); eq(sound.played.riffle, 1, "only from the second double on")
    ui:press("voitonmaksu"); run(ui, 0.1)
    eq(sound.music, nil, "collected")
end)

test("ui: PIENI and SUURI light up in turns", function()
    local ui = newMachine({ bet = 1 }, TWO_PAIR, "7c")
    dealAndKeep(ui)
    ui:press("tuplaus"); run(ui, 4)
    local seen = { pieni = false, suuri = false }
    for _ = 1, 90 do
        ui:update(1 / 60)
        truthy(ui:lit("pieni") ~= ui:lit("suuri"), "exactly one is lit")
        seen[ui:lit("pieni") and "pieni" or "suuri"] = true
    end
    truthy(seen.pieni and seen.suuri, "both get a turn")
end)

test("ui: example hands start when nobody plays, silently, and stop at a press", function()
    local ui, game, sound = newMachine({ bet = 1 }, NOTHING)
    run(ui, 60)
    truthy(ui.attract, "example hands")
    eq(next(sound.played), nil, "silent"); eq(game.pelit, 20, "costs nothing")
    ui:press("jako")
    eq(ui.attract, nil); eq(game.state, "hold", "the press deals a real hand")
    run(ui, 5)
    eq(ui.dealer.slots[1].card, game.hand[1], "real cards on the table")
end)

test("ui: example hands never interrupt a hand or a pending win", function()
    local ui, game = newMachine({ bet = 1 }, TWO_PAIR)
    ui:press("jako"); run(ui, 60)
    eq(ui.attract, nil, "holding")
    for slot = 1, 5 do ui:press(slot) end
    ui:press("jako"); run(ui, 60)
    eq(ui.attract, nil, "win pending"); eq(game.win, 3)
end)

test("ui: out of money the machine asks for coins and takes them", function()
    local ui, game, sound = newMachine({ pelit = 0 }, NOTHING)
    eq(ui:strip().message, "PUDOTA RAHAA")
    ui:press("jako")
    eq(sound.played.error, 1); eq(game.state, "ready")
    ui:press("coinSmall")
    eq(ui:strip().message, "PIENENNÄ PANOSTA", "1 mk is not enough for a 3 mk bet")
    ui:press("coinBig")
    eq(game.pelit, 6); eq(ui:strip().message, nil)
end)

test("ui: keys reach every button", function()
    local ui = newMachine({}, NOTHING)
    local pressed = {}
    function ui:press(id) pressed[id] = true end
    for _, key in ipairs({ "1", "2", "3", "4", "5", "t", "left", "right", "p", "v", "space", "j", "k", "a" }) do
        ui:keypressed(key)
    end
    for id in pairs(Layout.fit(1120, 720).buttons) do truthy(pressed[id], "key for " .. tostring(id)) end
end)

test("ui: the settings button only opens the panel", function()
    local ui, game = newMachine({}, NOTHING)
    ui:press("jako"); run(ui, 1)
    ui:press("settings")
    eq(ui.settings.isOpen, true); eq(ui.dealer.hurried, false, "does not speed up the cards")
    run(ui, 5)
    ui:press("settings")
    eq(ui.settings.isOpen, false); eq(game.state, "hold", "the hand goes on")
end)

test("ui: tapping a card holds it, tapping a button presses it", function()
    local ui, game = newMachine({}, NOTHING)
    local jako = ui.L.buttons.jako
    ui:clicked(jako.x + 5, jako.y + 5); run(ui, 5)
    eq(game.state, "hold")
    ui:clicked(ui.L.picture.x + 30, ui.L.picture.y + 150)
    eq(game.held[1], true)
end)

---------------------------------------------------------------------------
-- Jokeripokeri

local function buttonLines(ui, id)
    for _, button in ipairs(ui:buttonList()) do
        if button.id == id then return table.concat(button.lines, " ") end
    end
end

test("ui: the coin buttons say and insert the machine's own coins", function()
    local jokeri, euros = newJokeri({}, NOTHING)
    eq(buttonLines(jokeri, "coinSmall"), "PUDOTA 1 €"); eq(buttonLines(jokeri, "coinBig"), "PUDOTA 2 €")
    jokeri:press("coinBig"); eq(euros.pelit, 1200)
    jokeri:press("coinSmall"); eq(euros.pelit, 1300)
    local kulta = newMachine({}, NOTHING)
    eq(buttonLines(kulta, "coinSmall"), "PUDOTA 1 MK"); eq(buttonLines(kulta, "coinBig"), "PUDOTA 5 MK")
end)

test("ui: a red seven keeps the win and says why", function()
    local ui, game, sound = newJokeri({ bet = 5 }, TWO_PAIR, "7d")
    dealAndKeep(ui); ui:press("tuplaus"); run(ui, 4)
    ui:press("suuri")
    eq(ui:view().voitot, 0, "hidden while the card turns")
    run(ui, 0.35)
    eq(sound.played.keep, 1); eq(sound.played.lose, nil); eq(sound.played.bigwin, nil)
    eq(ui:strip().right, "PUNAINEN 7"); eq(ui:view().congratulation, nil)
    run(ui, 3)
    eq(ui:view().voitot, 200); eq(game.state, "ready"); eq(ui:view().payTableVisible, true)
end)

test("ui: the extra joker sign waits for the cards and stays for its round", function()
    local ui, _, sound = newJokeri({ bet = 5 }, "Ah Ad Kc 5d 9s Kd Ks", NOTHING)
    ui:press("jako"); run(ui, 5)
    for slot = 1, 3 do ui:press(slot) end
    ui:press("jako"); run(ui, 1.5)
    eq(ui:view().extraJoker, false, "does not give the hand away")
    run(ui, 10)
    eq(ui:view().extraJoker, true); eq(sound.played.joker, 1); eq(sound.played.win, 1)
    ui:press("voitonmaksu"); run(ui, 3)
    ui:press("jako"); run(ui, 5); eq(ui:view().extraJoker, true, "during its round")
    for slot = 1, 5 do ui:press(slot) end
    ui:press("jako"); run(ui, 10); eq(ui:view().extraJoker, false)
end)

test("ui: even the main prize counts up in a couple of seconds", function()
    for _, new in ipairs({ newMachine, newJokeri }) do
        local ui, game = new({}, NOTHING)
        game.voitot = game.machine.mainPrize
        ui:countUp(game.machine.mainPrize)
        eq(ui:view().voitot, 0, "starts at the old amount")
        run(ui, 2.5)
        eq(ui.counting, nil); eq(ui:view().voitot, game.machine.mainPrize)
    end
end)

test("ui: paying out euros ends with nothing left", function()
    local ui, game, sound = newJokeri({ voitot = 340 }, NOTHING)
    ui:press("voitonmaksu")
    eq(ui:view().voitot, 340)
    run(ui, 3)
    eq(ui:view().voitot, 0); eq(game.voitot, 0); eq(sound.played.payout, 4, "3 coins and the change")
end)

test("ui: with 40 cents left the machine asks for a smaller bet", function()
    local ui, game = newJokeri({ pelit = 40, bet = 3 }, NOTHING)
    eq(ui:strip().message, "PIENENNÄ PANOSTA")
    game.bet = 2
    eq(ui:strip().message, nil)
end)

---------------------------------------------------------------------------
-- The settings panel

test("ui: the settings panel takes the buttons, and the game does not", function()
    local ui, game = newJokeri({}, NOTHING)
    ui:press("jako"); run(ui, 0.2)
    ui:press("settings"); eq(ui.settings.isOpen, true)
    ui:press(1); eq(ui.settings.machine, "kulta")
    ui:press("jako"); eq(ui.settings.isOpen, false); eq(ui.dealer.hurried, false, "only closes")
    run(ui, 5); eq(game.state, "hold"); eq(game.held[1], false)
end)

test("ui: VALITSE 1-4 change the four settings, VALITSE 5 closes the panel", function()
    local ui = newJokeri({}, NOTHING)
    ui:press("settings")
    for index, row in ipairs(Settings.ROWS) do
        local before = ui.settings[row.key]
        ui:press(index)
        truthy(ui.settings[row.key] ~= before, row.key); eq(ui.settings.isOpen, true)
    end
    ui:press(5); eq(ui.settings.isOpen, false)
end)

test("ui: every other button closes the panel and does nothing else", function()
    for _, id in ipairs({ "jako", "panos", "tuplaus", "pieni", "suuri", "voitonmaksu", "coinSmall", "coinBig" }) do
        local ui, game = newJokeri({ voitot = 500 }, NOTHING)
        ui:press("settings"); ui:press(id)
        eq(ui.settings.isOpen, false, id); eq(game.state, "ready", id)
        eq(game.pelit, 1000, id); eq(game.voitot, 500, id); eq(game.bet, 3, id)
    end
end)

test("ui: tapping a row changes it, tapping beside the rows does nothing", function()
    local ui = newJokeri({}, NOTHING)
    ui:press("settings")
    local row, picture = Picture.settingsRow(2), ui.L.picture
    ui:clicked(picture.x + row.x + 5, picture.y + row.y + 5)
    eq(ui.settings.cabinet, false); eq(ui.settings.isOpen, true)
    ui:clicked(picture.x + 5, picture.y + 5)
    eq(ui.settings.cabinet, false); eq(ui.settings.isOpen, true)
end)

test("ui: with the panel open, tapping where a card lies does not hold it", function()
    local ui, game = newJokeri({}, NOTHING)
    ui:press("jako"); run(ui, 5)
    ui:press("settings")
    ui:clicked(ui.L.picture.x + 30, ui.L.picture.y + Picture.CARD_Y + 5)
    eq(game.held[1], false)
end)

test("ui: a win goes on counting behind the panel and is not paid out", function()
    local ui, game = newJokeri({ bet = 5 }, FULL_HOUSE)
    dealAndKeep(ui)
    ui:press("voitonmaksu"); run(ui, 0.2)
    ui:press("settings"); run(ui, 3)
    eq(ui:view().voitot, 800, "counted")
    ui:press("voitonmaksu"); eq(game.voitot, 800, "only closes")
end)

test("ui: the panel in the middle of a double-up leaves the win at stake", function()
    local ui, game = newJokeri({ bet = 5 }, TWO_PAIR, "2c")
    dealAndKeep(ui)
    ui:press("tuplaus"); run(ui, 4)
    ui:press("settings"); run(ui, 1); ui:press("pieni")
    eq(game.state, "double", "PIENI only closed the panel"); eq(game.win, 200)
    ui:press("pieni"); run(ui, 1); eq(game.win, 400)
end)

test("ui: example hands stop for the panel and do not start behind it", function()
    local ui = newJokeri({}, NOTHING)
    run(ui, 60); truthy(ui.attract)
    ui:press("settings"); eq(ui.attract, nil)
    run(ui, 60); eq(ui.attract, nil)
end)

test("ui: only VALITSE 1-4 are lit while the panel is open", function()
    local ui = newJokeri({ voitot = 500 }, NOTHING)
    ui:press("settings")
    for id in pairs(ui.L.buttons) do
        eq(ui:lit(id), type(id) == "number" and id <= 4, tostring(id))
    end
end)

test("ui: the panel shows on both machines, because they share the settings", function()
    local settings = Settings.new()
    local jokeri, kulta = newJokeri({ settings = settings }, NOTHING), newMachine({ settings = settings }, NOTHING)
    eq(jokeri:view().settings, nil)
    jokeri:press("settings")
    eq(jokeri:view().settings, settings); eq(kulta:view().settings, settings)
end)

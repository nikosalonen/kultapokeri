local T = require("tests.lib")
local FakeLove = require("tests.fake_love")
local App = require("src.app")
local test, eq, truthy = T.test, T.eq, T.truthy

-- Starts the real app on a stand-in for LÖVE.
local function withApp(files, fn)
    local fake = FakeLove.new(files)
    FakeLove.with(fake, function() App.load(); fn(fake) end)
end

local function run(fake, seconds)
    for _ = 1, math.floor(seconds * 60) do
        App.update(1 / 60)
        fake.now = fake.now + 1 / 60
    end
end

local function deck(...)
    local hands = { ... }
    return function() return T.hand(table.remove(hands, 1)) end
end

test("app: switching in the middle of a double-up, and back, keeps the win at stake", function()
    withApp({}, function(fake)
        local jokeri = App.ui.game
        eq(jokeri.machine.id, "jokeri")
        jokeri.deckSource = deck("Ah Ad Kc Ks 9s 2d", "2c")
        App.keypressed("space"); run(fake, 5)
        for slot = 1, 4 do App.keypressed(tostring(slot)) end
        App.keypressed("space"); run(fake, 6)
        App.keypressed("t"); run(fake, 4)
        eq(jokeri.state, "double"); eq(jokeri.win, 120)

        App.keypressed("a"); App.keypressed("1"); App.keypressed("a")
        eq(App.ui.game.machine.id, "kulta"); eq(fake.files["money-jokeri.txt"], "940 120", "the win is yours if you stop")
        App.keypressed("space"); run(fake, 5)
        eq(fake.files["money.txt"], "17 0")

        App.keypressed("a"); App.keypressed("1"); App.keypressed("a")
        eq(App.ui.game, jokeri); eq(jokeri.state, "double"); eq(jokeri.win, 120)
        App.keypressed("left"); run(fake, 1)
        eq(jokeri.win, 240)
    end)
end)

test("app: key H clicks like a button and hides the cabinet", function()
    withApp({}, function(fake)
        App.keypressed("h")
        eq(App.sound.effects.click:isPlaying(), true); eq(App.ui.L.bare, true)
        truthy(fake.files["settings.txt"]:find("cabinet off"))
    end)
end)

test("app: Esc closes the panel like its button does, and does not quit", function()
    withApp({}, function(fake)
        App.keypressed("a"); run(fake, 60)
        App.keypressed("escape")
        eq(App.settings.isOpen, false); eq(fake.quits, 0)
        run(fake, 1)
        eq(App.ui.attract, nil, "no example hands right after closing")
        App.keypressed("escape"); eq(fake.quits, 1)
    end)
end)

test("app: a player of the live version keeps the marks and the hidden cabinet", function()
    withApp({ ["money.txt"] = "12 345", ["settings.txt"] = "cabinet off" }, function()
        eq(App.ui.game.machine.id, "jokeri"); eq(App.ui.game.pelit, 1000); eq(App.ui.L.bare, true)
        App.keypressed("a"); App.keypressed("1")
        eq(App.ui.game.pelit, 12); eq(App.ui.game.voitot, 345)
    end)
end)

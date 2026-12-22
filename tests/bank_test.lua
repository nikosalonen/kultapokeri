local T = require("tests.lib")
local Bank = require("src.bank")
local test, eq = T.test, T.eq

-- A bank on top of a table that stands in for the save folder.
local function bankWith(files)
    local writes = {}
    return Bank.new({
        read = function(name) return files[name] end,
        write = function(name, text)
            files[name] = text
            table.insert(writes, name)
        end,
    }), files, writes
end

test("bank: an old player keeps the marks and starts Jokeripokeri with 10 euros", function()
    local bank = bankWith({ ["money.txt"] = "12 345" })
    eq(bank:game("kulta").pelit, 12); eq(bank:game("kulta").voitot, 345)
    eq(bank:game("jokeri").pelit, 1000); eq(bank:game("jokeri").voitot, 0)
end)

test("bank: only the original machine reads the first version's pennies", function()
    local bank = bankWith({ ["credits.txt"] = "1980" })
    eq(bank:game("kulta").pelit, 20); eq(bank:game("jokeri").pelit, 1000)
end)

test("bank: each machine saves its own money", function()
    local bank, files = bankWith({})
    bank:game("jokeri"):insertCoin(200); bank:saveIfChanged("jokeri")
    bank:game("kulta"):insertCoin(5); bank:saveIfChanged("kulta")
    local again = bankWith(files)
    eq(again:game("jokeri").pelit, 1200); eq(again:game("kulta").pelit, 25)
end)

test("bank: the extra joker survives a restart", function()
    local bank, files = bankWith({})
    bank:game("jokeri").extraJoker = true
    bank:saveIfChanged("jokeri")
    eq(bankWith(files):game("jokeri").extraJoker, true)
end)

test("bank: a pending win is saved as yours", function()
    local bank, files = bankWith({ ["money-jokeri.txt"] = "300 50" })
    local game = bank:game("jokeri")
    game.state, game.win = "won", 200
    bank:saveIfChanged("jokeri")
    eq(bankWith(files):game("jokeri").voitot, 250)
end)

test("bank: writes only when something changed", function()
    local bank, _, writes = bankWith({})
    bank:game("jokeri")
    bank:saveIfChanged("jokeri"); eq(#writes, 0)
    bank:game("jokeri"):insertCoin(100)
    bank:saveIfChanged("jokeri"); bank:saveIfChanged("jokeri"); eq(#writes, 1)
end)

test("bank: a hand waits while the other machine is played", function()
    local bank = bankWith({})
    bank:game("jokeri"):deal(); bank:game("kulta"):deal()
    eq(bank:game("jokeri").state, "hold"); eq(#bank:game("jokeri").hand, 5)
end)

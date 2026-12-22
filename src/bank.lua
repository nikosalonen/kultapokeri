-- Keeps one game for each machine, and its saved money. The games never mix:
-- a hand on one machine waits while the player is at the other.
-- Pure Lua: `files` does the reading and writing.

local Game = require("src.game")
local Machines = require("src.machines")
local Save = require("src.save")

local Bank = {}
Bank.__index = Bank

-- files.read(name) returns the file's text or nil. files.write(name, text)
-- replaces the file.
function Bank.new(files, randomInt)
    return setmetatable({ files = files, randomInt = randomInt, games = {}, saved = {} }, Bank)
end

-- A pending win counts as yours, so it is not lost if the game closes.
local function moneyText(game)
    return Save.encode(game.pelit, game.voitot + game.win, game.extraJoker)
end

function Bank:game(machineId)
    if not self.games[machineId] then
        local machine = Machines[machineId]
        local oldText = machine.oldSaveFile and self.files.read(machine.oldSaveFile)
        local pelit, voitot, extraJoker = Save.decode(self.files.read(machine.saveFile), oldText)
        local game = Game.new({
            machine = machine, randomInt = self.randomInt,
            pelit = pelit, voitot = voitot, extraJoker = extraJoker,
        })
        self.games[machineId], self.saved[machineId] = game, moneyText(game)
    end
    return self.games[machineId]
end

function Bank:saveIfChanged(machineId)
    local text = moneyText(self:game(machineId))
    if text ~= self.saved[machineId] then
        self.files.write(Machines[machineId].saveFile, text)
        self.saved[machineId] = text
    end
end

return Bank

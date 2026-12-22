-- Plays the effects and tunes. All sounds are made in code at startup, so no
-- audio files are needed.
--
-- There are four channels: the chip's noise, coins and button clicks, the extra
-- joker, and the music. A new sound cuts off the one before it on the same
-- channel.

local Music = require("src.music")
local Effects = require("src.effects")

local RATE = 22050
local WORK_PER_FRAME = 0.003   -- seconds spent on preparing tunes in one frame

local function newSource(samples, yield)
    local data = love.sound.newSoundData(#samples, RATE, 16, 1)
    for i = 1, #samples do
        data:setSample(i - 1, samples[i])
        if yield and i % 2048 == 0 then yield() end
    end
    return love.audio.newSource(data, "static")
end

local Sound = {}
Sound.__index = Sound

function Sound.new()
    local self = setmetatable({ muted = false, effects = {}, playing = {}, tunes = {} }, Sound)
    for name in pairs(Effects.LIST) do
        self.effects[name] = newSource(Effects.render(name, RATE))
    end
    -- Tunes take longer to make, so they are prepared bit by bit while the game
    -- runs, in the order a player can first need them.
    self.unfinished = {}
    for level = 1, math.max(#Music.WAITING_SPEEDS, #Music.TUPLAUS_SPEEDS) do
        self:addTune("waiting", level, Music.WAITING, Music.WAITING_SPEEDS[level])
        self:addTune("tuplaus", level, Music.TUPLAUS, Music.TUPLAUS_SPEEDS[level])
    end
    return self
end

function Sound:addTune(name, level, song, stepSeconds)
    if not stepSeconds then return end
    local tune = {}
    tune.work = coroutine.create(function()
        tune.source = newSource(Music.render(song, RATE, stepSeconds, coroutine.yield), coroutine.yield)
        tune.source:setLooping(true)
    end)
    self.tunes[name] = self.tunes[name] or {}
    self.tunes[name][level] = tune
    table.insert(self.unfinished, tune)
end

local function continueWork(tune)
    local ok, message = coroutine.resume(tune.work)
    if not ok then error(message) end
end

-- Call once a frame.
function Sound:update()
    local stopAt = love.timer.getTime() + WORK_PER_FRAME
    while self.unfinished[1] and love.timer.getTime() < stopAt do
        if self.unfinished[1].source then
            table.remove(self.unfinished, 1)
        else
            continueWork(self.unfinished[1])
        end
    end
end

-- Keeps a looping tune playing: "waiting", "tuplaus", or nil for silence. A
-- higher level is faster. Call it every frame.
function Sound:setMusic(name, level)
    local wanted = nil
    if name and not self.muted then
        local tune = self.tunes[name][math.min(level, #self.tunes[name])]
        while not tune.source do continueWork(tune) end
        wanted = tune.source
    end
    if self.music and self.music ~= wanted then self.music:stop() end   -- also rewinds
    self.music = wanted
    -- The waiting tune lets the sounds of the win finish first.
    local mustWait = name == "waiting" and (self:isBusy("chip") or self:isBusy("joker"))
    if wanted and not mustWait and not wanted:isPlaying() then wanted:play() end
end

function Sound:isBusy(channel)
    local source = self.playing[channel]
    return source ~= nil and source:isPlaying()
end

function Sound:play(name)
    if self.muted then return end
    local channel = Effects.CHANNELS[name] or "chip"
    if self.playing[channel] then self.playing[channel]:stop() end
    self.playing[channel] = self.effects[name]
    self.playing[channel]:play()
end

function Sound:setMuted(muted)
    self.muted = muted
    if muted then
        for _, source in pairs(self.playing) do source:stop() end
    end
end

return Sound

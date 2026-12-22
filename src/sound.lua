-- Beeps and jingles synthesised at startup, in the style of the original
-- machine's sound chip. It could play only one voice at a time, so a new sound
-- always cuts off the one before it. No audio files needed.

local Music = require("src.music")

local RATE = 22050
local VOLUME = 0.22
local MUSIC_VOLUME = 0.8   -- music sits a little under the effects

local function square(freq, t)
    return (t * freq) % 1 < 0.5 and 1 or -1
end

-- Fills a sound buffer from sampleAt(t, duration) -> -1..1
local function render(duration, sampleAt)
    local count = math.floor(duration * RATE)
    local data = love.sound.newSoundData(count, RATE, 16, 1)
    for i = 0, count - 1 do
        data:setSample(i, sampleAt(i / RATE, duration) * VOLUME)
    end
    return data
end

-- A single decaying square-wave tone.
local function blip(freq, duration, decay)
    return render(duration, function(t)
        return square(freq, t) * math.exp(-t * (decay or 20))
    end)
end

-- Notes played one after another: { {freq, seconds}, ... }
local function melody(notes)
    local total = 0
    for _, note in ipairs(notes) do total = total + note[2] end
    return render(total, function(t)
        local start = 0
        for _, note in ipairs(notes) do
            if t < start + note[2] then
                local local_t = t - start
                local gate = local_t < note[2] * 0.85 and 1 or 0
                return square(note[1], t) * gate * math.exp(-local_t * 4)
            end
            start = start + note[2]
        end
        return 0
    end)
end

-- A steady, quiet tick for the slow turn of the last card.
local function ticking(duration)
    return render(duration, function(t)
        local beat = (t * 9) % 1
        if beat > 0.12 then return 0 end
        return square(330 + 110 * (t / duration), t) * 0.6
    end)
end

-- Noise that fades out: cards rustling. A longer hold makes rougher noise.
local function rustle(duration, hold, decay)
    local value, left = 0, 0
    return render(duration, function(t)
        if left <= 0 then
            value, left = love.math.random() * 2 - 1, hold
        end
        left = left - 1
        return value * math.exp(-t * decay)
    end)
end

-- A coin hitting metal: two high tones that do not fit together.
local function clink(duration, decay)
    return render(duration, function(t)
        return (square(2490, t) + square(3730, t)) * 0.5 * math.exp(-t * decay)
    end)
end

local function soundDataFrom(samples, volume)
    local data = love.sound.newSoundData(#samples, RATE, 16, 1)
    for i = 1, #samples do
        data:setSample(i - 1, samples[i] * volume)
    end
    return data
end

local Sound = {}
Sound.__index = Sound

function Sound.new()
    local self = setmetatable({ muted = false, sources = {} }, Sound)
    local buffers = {
        -- cards
        shuffle = rustle(0.13, 2, 22),
        drop = rustle(0.05, 6, 70),
        flip = blip(1100, 0.03, 60),
        discard = rustle(0.10, 4, 35),
        suspense = ticking(2.3),
        -- buttons and money
        hold = blip(740, 0.07, 25),
        release = blip(494, 0.07, 25),
        bet = blip(988, 0.06, 30),
        error = blip(160, 0.20, 8),
        coin = clink(0.30, 14),
        payout = clink(0.09, 40),
        tick = blip(1760, 0.02, 80),
        -- results
        win = melody({ { 523, 0.07 }, { 659, 0.07 }, { 784, 0.07 }, { 1047, 0.18 } }),
        bigwin = melody({
            { 523, 0.08 }, { 659, 0.08 }, { 784, 0.08 }, { 1047, 0.08 },
            { 784, 0.08 }, { 1047, 0.08 }, { 1319, 0.08 }, { 1568, 0.35 },
        }),
        doublewin = melody({ { 784, 0.06 }, { 988, 0.06 }, { 1175, 0.06 }, { 1568, 0.20 } }),
        lose = blip(150, 0.28, 3),
    }
    for name, buffer in pairs(buffers) do
        self.sources[name] = love.audio.newSource(buffer, "static")
    end
    local tune = Music.render(Music.TUPLAUS, RATE)
    self.music = love.audio.newSource(soundDataFrom(tune, VOLUME * MUSIC_VOLUME), "static")
    self.music:setLooping(true)
    return self
end

-- Keeps the looping music playing while `on` is true. Call it every frame.
-- The music waits while an effect is sounding.
function Sound:setMusic(on)
    if not on or self.muted then
        self.music:stop()   -- also rewinds, so it starts from the top next time
    elseif not self.music:isPlaying() and not (self.voice and self.voice:isPlaying()) then
        self.music:play()
    end
end

function Sound:play(name)
    if self.muted then return end
    if self.voice then self.voice:stop() end
    self.music:pause()
    self.voice = self.sources[name]
    self.voice:play()
end

function Sound:toggleMute()
    self.muted = not self.muted
    if self.muted and self.voice then self.voice:stop() end
end

return Sound

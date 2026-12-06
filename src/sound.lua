-- Beeps and jingles synthesised at startup, in the style of a 90s machine's
-- square-wave sound chip. No audio files needed.

local Music = require("src.music")

local RATE = 22050
local VOLUME = 0.22
local MUSIC_VOLUME = 0.75   -- music sits a little under the effects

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

local function sweep(fromFreq, toFreq, duration)
    local phase, lastT = 0, 0
    return render(duration, function(t, length)
        local freq = fromFreq + (toFreq - fromFreq) * (t / length)
        phase = phase + freq * (t - lastT)
        lastT = t
        return ((phase % 1) < 0.5 and 1 or -1) * (1 - t / length)
    end)
end

local function drumRoll(duration)
    return render(duration, function(t)
        local beat = (t * 22) % 1
        if beat > 0.4 then return 0 end
        return square(180 + 400 * (t / duration), t) * (1 - beat / 0.4)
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
        click = blip(1100, 0.03, 60),
        hold = blip(740, 0.07, 25),
        release = blip(494, 0.07, 25),
        bet = blip(988, 0.06, 30),
        tick = blip(1760, 0.02, 80),
        error = blip(160, 0.20, 8),
        coin = melody({ { 1568, 0.06 }, { 2093, 0.16 } }),
        win = melody({ { 523, 0.07 }, { 659, 0.07 }, { 784, 0.07 }, { 1047, 0.18 } }),
        bigwin = melody({
            { 523, 0.08 }, { 659, 0.08 }, { 784, 0.08 }, { 1047, 0.08 },
            { 784, 0.08 }, { 1047, 0.08 }, { 1319, 0.08 }, { 1568, 0.35 },
        }),
        doubleStart = melody({ { 880, 0.05 }, { 1175, 0.08 } }),
        doublewin = melody({ { 784, 0.06 }, { 988, 0.06 }, { 1175, 0.06 }, { 1568, 0.20 } }),
        lose = sweep(440, 90, 0.5),
        suspense = drumRoll(0.7),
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
function Sound:setMusic(on)
    local playing = self.music:isPlaying()
    if on and not self.muted then
        if not playing then self.music:play() end
    elseif playing then
        self.music:stop()   -- also rewinds, so it starts from the top next time
    end
end

function Sound:play(name)
    if self.muted then return end
    local source = self.sources[name]
    if source then
        source:clone():play()
    end
end

function Sound:toggleMute()
    self.muted = not self.muted
end

return Sound

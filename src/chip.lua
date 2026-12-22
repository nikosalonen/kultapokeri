-- A small model of the original machine's sound chip and speaker: shaped
-- noise, square waves, and the honky sound of a speaker in a wooden cabinet.
-- Pure Lua, so sounds can be tested and measured without LÖVE.
--
-- Sounds are lists of samples. The numbers here and in src/effects.lua were
-- measured from videos of real machines; see the design document.

local Chip = {}

-- The chip's noise: a 15-bit shift register, clocked clockHz times a second.
local function noiseSource(rate, clockHz)
    local register, phase, step = 0x4000, 0, clockHz / rate
    local value = 1
    return function()
        phase = phase + step
        while phase >= 1 do
            phase = phase - 1
            local low, nextBit = register % 2, math.floor(register / 2) % 2
            register = math.floor(register / 2) + (low ~= nextBit and 0x4000 or 0)
            value = low == 1 and 1 or -1
        end
        return value
    end
end

-- Adds noise to samples. shape is a list of { seconds, level } points joined
-- by straight lines. options.level scales it, and options.flutter (0-1) makes
-- the level shake, like a crowd.
function Chip.addNoise(samples, rate, startTime, shape, options)
    options = options or {}
    local flutter, loudness = options.flutter or 0, options.level or 1
    local nextNoise = noiseSource(rate, options.clock or 7000)
    local flutterNoise = noiseSource(rate, 24)
    local first = math.floor(startTime * rate)
    for i = 2, #shape do
        local from, to = shape[i - 1], shape[i]
        local a, b = math.floor(from[1] * rate), math.floor(to[1] * rate)
        for s = a, b - 1 do
            local level = (from[2] + (to[2] - from[2]) * (s - a) / (b - a)) * loudness
            if flutter > 0 then level = level * (1 - flutter * (0.5 + 0.5 * flutterNoise())) end
            local index = first + s + 1
            samples[index] = (samples[index] or 0) + nextNoise() * level
        end
    end
end

-- Adds a pure tone that dies away: the ring of a coin.
function Chip.addRing(samples, rate, startTime, freq, level, decay)
    local first, count = math.floor(startTime * rate), math.floor(5 / decay * rate)
    for s = 0, count - 1 do
        local t = s / rate
        local index = first + s + 1
        samples[index] = (samples[index] or 0) + math.sin(2 * math.pi * freq * t) * level * math.exp(-t * decay)
    end
end

function Chip.silence(rate, seconds)
    local samples = {}
    for i = 1, math.floor(seconds * rate) do samples[i] = 0 end
    return samples
end

-- Standard second-order filters (Robert Bristow-Johnson's cookbook).
local function biquad(kind, rate, freq, q, gainDb)
    local w = 2 * math.pi * freq / rate
    local cosW, alpha = math.cos(w), math.sin(w) / (2 * q)
    local b0, b1, b2, a0, a1, a2
    if kind == "highpass" then
        b0, b1, b2 = (1 + cosW) / 2, -(1 + cosW), (1 + cosW) / 2
        a0, a1, a2 = 1 + alpha, -2 * cosW, 1 - alpha
    elseif kind == "lowpass" then
        b0, b1, b2 = (1 - cosW) / 2, 1 - cosW, (1 - cosW) / 2
        a0, a1, a2 = 1 + alpha, -2 * cosW, 1 - alpha
    else   -- peak: raises or lowers a band
        local gain = 10 ^ (gainDb / 40)
        b0, b1, b2 = 1 + alpha * gain, -2 * cosW, 1 - alpha * gain
        a0, a1, a2 = 1 + alpha / gain, -2 * cosW, 1 - alpha / gain
    end
    return { b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0 }
end

-- How the cabinet's speaker colours the sound: no deep bass, a strong hump
-- around 1300 Hz, a hole near 4000 Hz and a small bump at 5000 Hz.
local SPEAKER = {
    { "highpass", 420, 0.8 },
    { "peak", 1350, 1.1, 12 },
    { "peak", 3900, 2.2, -15 },
    { "lowpass", 5200, 1.6 },
}

-- Filters samples in place. It calls yield now and then, if given, so that a
-- long tune can be prepared a little at a time.
function Chip.speaker(samples, rate, yield)
    for _, stage in ipairs(SPEAKER) do
        local c = biquad(stage[1], rate, stage[2], stage[3], stage[4])
        local b0, b1, b2, a1, a2 = c[1], c[2], c[3], c[4], c[5]
        local x1, x2, y1, y2 = 0, 0, 0, 0
        for i = 1, #samples do
            local x = samples[i]
            local y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
            x2, x1, y2, y1 = x1, x, y1, y
            samples[i] = y
            if yield and i % 2048 == 0 then yield() end
        end
    end
    return samples
end

-- Adds one note of a pulse wave. duty is the part of each wave that is high:
-- 0.5 is a hollow square wave, a small value is a buzzing bass. The level
-- falls by decay per second, in steps of 2 dB like the chip's volume control.
function Chip.addPulse(samples, rate, startTime, seconds, freq, options)
    local first, count = math.floor(startTime * rate), math.floor(seconds * rate)
    local duty, decay = options.duty or 0.5, options.decay or 0
    local dcOffset = 2 * duty - 1   -- a narrow pulse is not centred on zero
    local attack, release = 0.002 * rate, 0.004 * rate
    local stepSamples = decay > 0 and math.max(1, math.floor(0.2303 / decay * rate)) or count + 1
    local phase, step, level = 0, freq / rate, options.level
    for s = 0, count - 1 do
        if s > 0 and s % stepSamples == 0 then level = level * 0.7943 end
        local edge = math.min(1, s / attack, (count - 1 - s) / release)   -- no clicks
        local index = first + s + 1
        samples[index] = (samples[index] or 0) + ((phase < duty and 1 or -1) - dcOffset) * level * edge
        phase = (phase + step) % 1
    end
end

-- Scales samples in place so that the loudest one has the given level.
function Chip.normalise(samples, level)
    local loudest = 0
    for i = 1, #samples do loudest = math.max(loudest, math.abs(samples[i])) end
    if loudest > 0 then
        for i = 1, #samples do samples[i] = samples[i] * level / loudest end
    end
    return samples
end

return Chip

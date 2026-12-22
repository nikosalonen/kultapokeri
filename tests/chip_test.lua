local T = require("tests.lib")
local Chip = require("src.chip")
local Effects = require("src.effects")
local test, eq, truthy = T.test, T.eq, T.truthy

local RATE = 22050

local function loudness(samples, from, to)
    local sum, first, last = 0, math.floor(from * RATE) + 1, math.min(#samples, math.floor(to * RATE))
    for i = first, last do sum = sum + samples[i] ^ 2 end
    return math.sqrt(sum / (last - first + 1))
end

-- Strength of one frequency (Goertzel's method).
local function strength(samples, freq)
    local c, a, b = 2 * math.cos(2 * math.pi * freq / RATE), 0, 0
    for i = 1, #samples do a, b = samples[i] + c * a - b, a end
    return math.sqrt(a * a + b * b - c * a * b) / #samples
end

test("the speaker lifts 1300 Hz and drops the bass and the highs", function()
    local function through(freq)
        local samples = {}
        for i = 1, RATE / 5 do samples[i] = math.sin(2 * math.pi * freq * i / RATE) end
        return strength(Chip.speaker(samples, RATE), freq)
    end
    local middle = through(1300)
    truthy(middle > 5 * through(200), "bass")
    truthy(middle > 5 * through(3900), "the hole near 4000 Hz")
    truthy(middle > 10 * through(9000), "highs")
end)

test("a pulse note has the right pitch and dies away", function()
    local samples = Chip.silence(RATE, 0.3)
    Chip.addPulse(samples, RATE, 0, 0.3, 440, { level = 0.5, decay = 14 })
    truthy(strength(samples, 440) > 5 * strength(samples, 554), "pitch")
    truthy(loudness(samples, 0, 0.05) > 5 * loudness(samples, 0.2, 0.25), "decay")
    eq(#samples, math.floor(0.3 * RATE), "no extra samples")
end)

test("noise follows its shape", function()
    local samples = Chip.silence(RATE, 0.4)
    Chip.addNoise(samples, RATE, 0.1, { { 0, 0 }, { 0.1, 1 }, { 0.2, 0 } })
    eq(loudness(samples, 0, 0.1), 0, "silent before the start")
    truthy(loudness(samples, 0.18, 0.22) > 2 * loudness(samples, 0.1, 0.14), "swells")
    eq(loudness(samples, 0.31, 0.4), 0, "silent after the end")
end)

for name, recipe in pairs(Effects.LIST) do
    test("effect " .. name .. " is as loud as its recipe says and ends quietly", function()
        local samples = Effects.render(name, RATE)
        local loudest = 0
        for i = 1, #samples do loudest = math.max(loudest, math.abs(samples[i])) end
        truthy(math.abs(loudest - recipe.level) < 0.001, "loudest " .. loudest)
        truthy(math.abs(samples[#samples]) < 0.03, "no click at the end")
        eq(samples[#samples + 1], nil)
        for i = 1, #samples do assert(samples[i], "no gaps") end
    end)
end

test("the bet beeps higher for every mark", function()
    local previous = 0
    for bet = 1, 5 do
        local samples, best, pitch = Effects.render("bet" .. bet, RATE), 0, nil
        for hz = 450, 900, 5 do
            local s = strength(samples, hz)
            if s > best then best, pitch = s, hz end
        end
        truthy(pitch > previous + 20, "bet " .. bet .. " is at " .. pitch .. " Hz")
        previous = pitch
    end
end)

-- The strongest frequency between two moments of an effect.
local function pitch(samples, from, to)
    local part, best, found = {}, 0, nil
    for i = math.floor(from * RATE) + 1, math.min(#samples, math.floor(to * RATE)) do table.insert(part, samples[i]) end
    for hz = 450, 1150, 10 do
        local s = strength(part, hz)
        if s > best then best, found = s, hz end
    end
    return found
end

test("the extra joker and the red seven play rising notes", function()
    for name, notes in pairs({ joker = 4, keep = 2 }) do
        local recipe, previous = Effects.LIST[name], 0
        eq(#recipe.notes, notes, name)
        local samples = Effects.render(name, RATE)
        for i, note in ipairs(recipe.notes) do
            local hz = pitch(samples, note[1], note[1] + 0.08)
            truthy(hz > previous + 40, name .. " note " .. i .. " is at " .. hz .. " Hz")
            previous = hz
        end
    end
end)

test("the extra joker sounds together with the win, after its three knocks", function()
    truthy(Effects.MECHANICAL.joker, "on the second channel")
    truthy(Effects.LIST.joker.notes[1][1] >= Effects.seconds(Effects.LIST.win))
end)

test("a won double-up is four pairs of a light and a heavy burst", function()
    local samples = Effects.render("doublewin", RATE)
    for pair = 0, 3 do
        local light = loudness(samples, pair * 0.8, pair * 0.8 + 0.08)
        local heavy = loudness(samples, pair * 0.8 + 0.24, pair * 0.8 + 0.32)
        truthy(heavy > 1.3 * light and light > 0.01, "pair " .. pair)
        truthy(loudness(samples, pair * 0.8 + 0.5, pair * 0.8 + 0.75) < 0.1 * light, "pause after pair " .. pair)
    end
end)

test("the top win swells to the end", function()
    local samples = Effects.render("bigwin", RATE)
    truthy(loudness(samples, 2.4, 2.9) > 1.4 * loudness(samples, 0.8, 1.3))
    truthy(loudness(samples, 0.8, 1.3) > 1.4 * loudness(samples, 0, 0.4))
end)

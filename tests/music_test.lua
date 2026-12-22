local T = require("tests.lib")
local Music = require("src.music")
local test, eq, truthy = T.test, T.eq, T.truthy

local function near(actual, expected, label)
    truthy(math.abs(actual - expected) < 0.01, (label or "") .. " " .. actual .. " ~ " .. expected)
end

test("note names turn into frequencies", function()
    near(Music.noteFreq("A4"), 440)
    near(Music.noteFreq("A5"), 880)
    near(Music.noteFreq("A2"), 110)
    near(Music.noteFreq("C5"), 523.25)
    near(Music.noteFreq("G#4"), 415.30)
end)

test("a pattern has one step per token: notes, rests (.) and holds (-)", function()
    local notes, steps = Music.parse("A4 . C5 - - | E5 D5")
    eq(steps, 7, "bar lines (|) are not steps")
    eq(#notes, 4)
    eq(notes[1].start, 0); eq(notes[1].steps, 1)
    eq(notes[2].start, 2); eq(notes[2].steps, 3, "C5 is held for two more steps")
    eq(notes[3].start, 5)
end)

test("a hold must follow a note", function()
    truthy(not pcall(Music.parse, "A4 . -"), "a hold after a rest is an error")
end)

for name, song in pairs({ TUPLAUS = Music.TUPLAUS, WAITING = Music.WAITING }) do
    test(name .. ": every voice and the drums have the same whole number of bars", function()
        local _, length = Music.parse(song.voices[1].pattern)
        for i, voice in ipairs(song.voices) do
            local _, steps = Music.parse(voice.pattern)
            eq(steps, length, "voice " .. i)
        end
        local _, drumSteps = song.drums:gsub("[x.]", "")
        eq(drumSteps, length, "drums")
        eq(length % 8, 0, "whole bars of 8 steps")
    end)

    test(name .. ": loops cleanly and stays in range", function()
        local rate, stepSeconds = 22050, 0.14
        local _, steps = Music.parse(song.voices[1].pattern)
        local samples = Music.render(song, rate, stepSeconds)
        eq(#samples, math.floor(steps * stepSeconds * rate), "exact length")
        local loudest = 0
        for i = 1, #samples do loudest = math.max(loudest, math.abs(samples[i])) end
        truthy(math.abs(loudest - song.level) < 0.001, "loudest " .. loudest)
        truthy(math.abs(samples[1]) < 0.05 and math.abs(samples[#samples]) < 0.05, "no click at the seam")
    end)
end

test("a tune prepared in small parts is the same as one made at once", function()
    local pauses = 0
    local parts = Music.render(Music.WAITING, 22050, 0.1, function() pauses = pauses + 1 end)
    local whole = Music.render(Music.WAITING, 22050, 0.1)
    truthy(pauses > 10, "pauses")
    eq(#parts, #whole)
    for i = 1, #whole, 97 do eq(parts[i], whole[i]) end
end)

test("both tunes speed up after a double", function()
    for _, speeds in ipairs({ Music.TUPLAUS_SPEEDS, Music.WAITING_SPEEDS }) do
        for i = 2, #speeds do truthy(speeds[i] < speeds[i - 1]) end
    end
end)

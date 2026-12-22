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

test("one voice: rests are filled with the bass note, holds are kept", function()
    eq(Music.oneVoice("A4 . | C5 - . .", "A2 . A3 . | F2 ."), "A4 A2 C5 - F2 F2")
end)

test("the tuplaus tune has one voice, like the original sound chip", function()
    eq(#Music.TUPLAUS.voices, 1)
end)

test("every voice of the tuplaus tune has the same whole number of bars", function()
    local length
    for _, voice in ipairs(Music.TUPLAUS.voices) do
        local _, steps = Music.parse(voice.pattern)
        length = length or steps
        eq(steps, length, "voices line up")
    end
    eq(length % 16, 0, "whole bars of 16 steps")
end)

test("the rendered tune loops cleanly and stays in range", function()
    local rate = 8000
    local samples = Music.render(Music.TUPLAUS, rate)
    local stepSamples = math.floor(Music.TUPLAUS.stepSeconds * rate)
    local _, steps = Music.parse(Music.TUPLAUS.voices[1].pattern)
    eq(#samples, steps * stepSamples, "length is a whole number of steps")
    local loudest = 0
    for i = 1, #samples do loudest = math.max(loudest, math.abs(samples[i])) end
    truthy(loudest > 0.2, "it makes a sound")
    truthy(loudest <= 1, "no clipping")
    near(samples[1], 0, "starts silent, so the loop has no click")
    truthy(math.abs(samples[#samples]) < 0.05, "ends near silence")
end)

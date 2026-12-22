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

-- The double-up tune is saloon piano: the left hand jumps between a bass note
-- on beats 1 and 3 and a chord note on beats 2 and 4 of every bar.
local SALOON = {
    { "C", "E", "G" }, { "C", "E", "G" }, { "F", "A", "C" }, { "C", "E", "G" },
    { "A", "C#", "E", "G" }, { "D", "F#", "A", "C" }, { "G", "B", "D", "F" }, { "C", "E", "G" },
}

local function belongs(freq, chord)
    for _, name in ipairs(chord) do
        local octaves = math.log(freq / Music.noteFreq(name .. "4")) / math.log(2)
        if math.abs(octaves - math.floor(octaves + 0.5)) < 0.01 then return true end
    end
    return false
end

test("the double-up tune has the left hand of a saloon piano", function()
    local _, chords, bass = unpack(Music.TUPLAUS.voices)
    local starts = { bass = {}, chords = {} }
    for name, voice in pairs({ bass = bass, chords = chords }) do
        for _, note in ipairs((Music.parse(voice.pattern))) do starts[name][note.start] = note end
    end
    for bar = 0, #SALOON - 1 do
        for _, step in ipairs({ 0, 4 }) do
            local note = starts.bass[bar * 8 + step]
            truthy(note and belongs(note.freq, SALOON[bar + 1]), "bass, bar " .. bar + 1 .. ", step " .. step)
        end
        for _, step in ipairs({ 2, 6 }) do
            local note = starts.chords[bar * 8 + step]
            truthy(note and belongs(note.freq, SALOON[bar + 1]), "chord, bar " .. bar + 1 .. ", step " .. step)
        end
    end
end)

test("the double-up tune's melody fits the chords, is syncopated and comes home to C", function()
    local melody = Music.parse(Music.TUPLAUS.voices[1].pattern)
    local fitting, offBeat, last = 0, 0, nil
    for _, note in ipairs(melody) do
        if belongs(note.freq, SALOON[math.floor(note.start / 8) + 1]) then fitting = fitting + 1 end
        if note.start % 2 == 1 and note.steps > 1 then offBeat = offBeat + 1 end
        if note.start >= 56 and note.start % 4 == 0 and not last then last = note end
    end
    truthy(fitting / #melody > 0.75, "fitting notes " .. fitting .. " of " .. #melody)
    truthy(offBeat >= 6, "long notes between the beats: " .. offBeat)
    truthy(belongs(last.freq, { "C" }), "home note")
end)

test("both tunes speed up after a double", function()
    for _, speeds in ipairs({ Music.TUPLAUS_SPEEDS, Music.WAITING_SPEEDS }) do
        for i = 2, #speeds do truthy(speeds[i] < speeds[i - 1]) end
    end
end)

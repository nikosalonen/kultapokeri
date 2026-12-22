-- Looping chip music written as text patterns, rendered to samples.
-- Pure Lua so it can be tested (and written to a WAV file) without LÖVE.
--
-- A pattern has one token per step:
--   "A4", "C#5"  play a note        "."  rest
--   "-"          hold the note      "|"  bar line, ignored

local Chip = require("src.chip")

local Music = {}

local SEMITONES_FROM_A = { C = -9, D = -7, E = -5, F = -4, G = -2, A = 0, B = 2 }

function Music.noteFreq(name)
    local letter, sharp, octave = name:match("^([A-G])(#?)(%d)$")
    assert(letter, "bad note name: " .. tostring(name))
    local semitones = SEMITONES_FROM_A[letter] + (sharp == "#" and 1 or 0)
        + (tonumber(octave) - 4) * 12
    return 440 * 2 ^ (semitones / 12)
end

-- Returns a list of { start, steps, freq } and the pattern length in steps.
function Music.parse(pattern)
    local notes, step, previous = {}, 0, nil
    for token in pattern:gmatch("%S+") do
        if token ~= "|" then
            if token == "-" then
                assert(previous, "a hold (-) must follow a note")
                previous.steps = previous.steps + 1
            elseif token == "." then
                previous = nil
            else
                previous = { start = step, steps = 1, freq = Music.noteFreq(token) }
                table.insert(notes, previous)
            end
            step = step + 1
        end
    end
    return notes, step
end

local DRUM = { { 0, 1 }, { 0.03, 0.7 }, { 0.09, 0.3 }, { 0.16, 0 } }

-- Returns a song as a list of samples. The last bits of notes that ring past
-- the end are cut, so the list loops at exactly the right length.
-- It calls yield now and then, if given, so that a long tune can be prepared a
-- little at a time.
function Music.render(song, rate, stepSeconds, yield)
    local _, steps = Music.parse(song.voices[1].pattern)
    local seconds = steps * stepSeconds
    local samples = Chip.silence(rate, seconds)
    local count = #samples

    for _, voice in ipairs(song.voices) do
        for _, note in ipairs((Music.parse(voice.pattern))) do
            Chip.addPulse(samples, rate, note.start * stepSeconds, note.steps * stepSeconds, note.freq, voice)
            if yield then yield() end
        end
    end
    local step = 0
    for token in song.drums:gmatch("[x.]") do
        if token == "x" then
            Chip.addNoise(samples, rate, step * stepSeconds, DRUM, { level = song.drumLevel })
            if yield then yield() end
        end
        step = step + 1
    end
    for i = #samples, count + 1, -1 do samples[i] = nil end

    Chip.speaker(samples, rate, yield)
    return Chip.normalise(samples, song.level)
end

local function bars(list) return table.concat(list, " | ") end

-- Both tunes are our own, not the original machine's: its double-up tune is a
-- composition by Kimmo Koskinen (1986). They copy the sound of the machine:
-- plucked square waves, a buzzing bass and noise drums.

-- The double-up tune. Koskinen was asked for saloon piano, as in Western films,
-- and this is a new tune to the same brief: a syncopated right hand over a left
-- hand that jumps between bass and chord. C-C-F-C-A7-D7-G7-C, eight bars.
Music.TUPLAUS = {
    level = 0.34,
    voices = {
        {   -- right hand
            duty = 0.5, level = 0.5, decay = 9,
            pattern = bars({
                "E5 G5 - E5 C6 - A5 G5", "E5 G5 - D#5 E5 - C5 .",
                "F5 A5 - F5 C6 - A5 F5", "G5 E5 - D#5 E5 G5 E5 C5",
                "C#5 E5 - G5 A5 - G5 E5", "D5 F#5 - A5 C6 - A5 F#5",
                "B5 D6 - B5 G5 A5 B5 D6", "C6 - G5 E5 C5 . B4 D5",
            }),
        },
        {   -- left hand, chords
            duty = 0.5, level = 0.32, decay = 16,
            pattern = bars({
                ". . E4 . . . G4 .", ". . E4 . . . G4 .", ". . A4 . . . F4 .", ". . G4 . . . E4 .",
                ". . G4 . . . C#4 .", ". . F#4 . . . C4 .", ". . F4 . . . B3 .", ". . E4 . . . G4 .",
            }),
        },
        {   -- left hand, bass
            duty = 1 / 16, level = 0.4,
            pattern = bars({
                "C2 - . . G1 - . .", "C2 - . . G1 - . .", "F1 - . . C2 - . .", "C2 - . . G1 - . .",
                "A1 - . . E2 - . .", "D2 - . . A1 - . .", "G1 - . . D2 - . .", "C2 - . . G1 - A1 B1",
            }),
        },
    },
    drums = bars({
        ". . x . . . x .", ". . x . . . x .", ". . x . . . x .", ". . x . . . x .",
        ". . x . . . x .", ". . x . . . x .", ". . x . . . x .", ". . x . x . x x",
    }),
    drumLevel = 0.2,
}

-- The quiet oom-pah that plays while a win waits for TUPLAUS or VOITONMAKSU.
Music.WAITING = {
    level = 0.17,
    voices = {
        {
            duty = 0.5, level = 0.4, decay = 13,
            pattern = ". A4 . C5 . A4 . E5 | . A4 . C5 . B4 . G#4",
        },
        {
            duty = 0.5, level = 0.25, decay = 13,
            pattern = ". E4 . A4 . E4 . C5 | . F4 . A4 . G4 . E4",
        },
        {
            duty = 1 / 16, level = 0.4,
            pattern = "A1 . E1 . A1 . E1 . | F1 . C2 . G1 . E1 .",
        },
    },
    drums = ". x . x . x . x | . x . x . x . x",
    drumLevel = 0.12,
}

-- Seconds per note. Both tunes speed up when a win has been doubled.
Music.TUPLAUS_SPEEDS = { 0.195, 0.17, 0.14 }
Music.WAITING_SPEEDS = { 0.30, 0.285, 0.255 }

return Music

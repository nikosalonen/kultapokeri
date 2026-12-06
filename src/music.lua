-- Looping chip music written as text patterns, rendered to samples.
-- Pure Lua so it can be tested (and written to a WAV file) without LÖVE.
--
-- A pattern has one token per step (a 16th note):
--   "A4", "C#5"  play a note        "."  rest
--   "-"          hold the note      "x"  noise hit (hi-hat)
--   "|"          bar line, ignored

local Music = {}

local SEMITONES_FROM_A = { C = -9, D = -7, E = -5, F = -4, G = -2, A = 0, B = 2 }

function Music.noteFreq(name)
    local letter, sharp, octave = name:match("^([A-G])(#?)(%d)$")
    assert(letter, "bad note name: " .. tostring(name))
    local semitones = SEMITONES_FROM_A[letter] + (sharp == "#" and 1 or 0)
        + (tonumber(octave) - 4) * 12
    return 440 * 2 ^ (semitones / 12)
end

-- Returns a list of { start, steps, freq | noise } and the pattern length in steps.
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
                previous = { start = step, steps = 1 }
                if token == "x" then
                    previous.noise = true
                else
                    previous.freq = Music.noteFreq(token)
                end
                table.insert(notes, previous)
            end
            step = step + 1
        end
    end
    return notes, step
end

-- Mixes all voices into a list of samples between -1 and 1.
function Music.render(song, rate)
    local stepSamples = math.floor(song.stepSeconds * rate)
    local attack = math.floor(0.002 * rate)
    local release = math.floor(0.006 * rate)
    local noiseLength = math.floor(0.03 * rate)
    local noiseState = 12345

    local parsed, totalSteps = {}, 0
    for i, voice in ipairs(song.voices) do
        local notes, steps = Music.parse(voice.pattern)
        parsed[i] = notes
        totalSteps = math.max(totalSteps, steps)
    end
    local samples = {}
    for i = 1, totalSteps * stepSamples do samples[i] = 0 end

    for i, voice in ipairs(song.voices) do
        local duty = voice.duty or 0.5
        local dcOffset = 2 * duty - 1   -- a narrow pulse wave is not centred on zero
        local decayPerSample = math.exp(-(voice.decay or 0) / rate)
        for _, note in ipairs(parsed[i]) do
            local first = note.start * stepSamples
            local length = math.floor((note.steps - (1 - song.gate)) * stepSamples)
            if note.noise then length = math.min(length, noiseLength) end
            local phase, step = 0, (note.freq or 0) / rate
            local envelope = voice.level
            for s = 0, length - 1 do
                local value
                if note.noise then
                    noiseState = (noiseState * 16807) % 2147483647
                    value = noiseState / 2147483647 * 2 - 1
                else
                    value = (phase < duty and 1 or -1) - dcOffset
                    phase = (phase + step) % 1
                end
                -- Short fades at both ends stop clicks.
                local edge = math.min(1, s / attack, (length - 1 - s) / release)
                local index = first + s + 1
                samples[index] = samples[index] + value * envelope * edge
                envelope = envelope * decayPerSample
            end
        end
    end
    return samples
end

local function bars(list) return table.concat(list, " | ") end

-- Original tune for the double-up wait: a fast A-minor loop over
-- Am-F-G-E, eight bars at about 167 beats per minute.
local LEAD = bars({
    "A4 . A4 C5 . A4 E5 . D5 . C5 . B4 . C5 .",
    "A4 . A4 C5 . A4 F5 . E5 . D5 . C5 . D5 .",
    "B4 . B4 D5 . B4 G5 . F5 . E5 . D5 . E5 .",
    "G#4 . B4 . E5 . G#5 . B5 - - . A5 . G#5 .",
    "A5 . E5 . C5 . E5 . A5 . E5 . C5 . B4 .",
    "A4 . C5 . F5 . A5 . G5 . F5 . E5 . D5 .",
    "D5 . G5 . B5 . G5 . F5 . D5 . B4 . D5 .",
    "E5 . G#5 . B5 . E6 . D6 . B5 . G#5 . E5 .",
})

local BASS_HALF = bars({
    "A2 . A3 . A2 . A3 . A2 . A3 . A2 . A3 .",
    "F2 . F3 . F2 . F3 . F2 . F3 . F2 . F3 .",
    "G2 . G3 . G2 . G3 . G2 . G3 . G2 . G3 .",
    "E2 . E3 . E2 . E3 . E2 . E3 . G#2 . B2 .",
})

local HATS_BAR = ". . x . . . x . . . x . . . x ."

Music.TUPLAUS = {
    stepSeconds = 0.09,
    gate = 0.8,   -- each note sounds for 80% of its last step
    voices = {
        { pattern = LEAD, duty = 0.25, level = 0.36, decay = 6 },
        { pattern = BASS_HALF .. " | " .. BASS_HALF, duty = 0.5, level = 0.28, decay = 4 },
        { pattern = bars({ HATS_BAR, HATS_BAR, HATS_BAR, HATS_BAR,
                           HATS_BAR, HATS_BAR, HATS_BAR, HATS_BAR }), level = 0.10, decay = 120 },
    },
}

return Music

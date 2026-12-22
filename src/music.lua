-- Looping chip music written as text patterns, rendered to samples.
-- Pure Lua so it can be tested (and written to a WAV file) without LÖVE.
--
-- A pattern has one token per step (a 16th note):
--   "A4", "C#5"  play a note        "."  rest
--   "-"          hold the note      "|"  bar line, ignored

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

-- Fills the rests of a tune with the bass note sounding at that moment. This is
-- how a chip that can play only one note at a time fakes an accompaniment.
function Music.oneVoice(lead, bass)
    local function tokens(pattern)
        local list = {}
        for token in pattern:gmatch("%S+") do
            if token ~= "|" then table.insert(list, token) end
        end
        return list
    end
    local bassTokens, merged, bassNote = tokens(bass), tokens(lead), "."
    for step, token in ipairs(merged) do
        local bassToken = bassTokens[step]
        if bassToken and bassToken:match("^%u") then bassNote = bassToken end
        if token == "." then merged[step] = bassNote end
    end
    return table.concat(merged, " ")
end

-- Mixes all voices into a list of samples between -1 and 1.
function Music.render(song, rate)
    local stepSamples = math.floor(song.stepSeconds * rate)
    local attack = math.floor(0.002 * rate)
    local release = math.floor(0.006 * rate)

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
            local phase, step = 0, note.freq / rate
            local envelope = voice.level
            for s = 0, length - 1 do
                local value = (phase < duty and 1 or -1) - dcOffset
                phase = (phase + step) % 1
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

-- Our own tune for the double-up wait, not the original machine's: a fast
-- A-minor loop over Am-F-G-E, eight bars at about 167 beats per minute.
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

Music.TUPLAUS = {
    stepSeconds = 0.09,
    gate = 0.8,   -- each note sounds for 80% of its last step
    voices = {
        { pattern = Music.oneVoice(LEAD, BASS_HALF .. " | " .. BASS_HALF), duty = 0.5, level = 0.5, decay = 5 },
    },
}

return Music

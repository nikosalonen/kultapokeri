-- Every sound effect, as a recipe for src/chip.lua. In the original, cards,
-- holds, wins and losses are all bursts of noise with different shapes. Only
-- changing the bet, the extra joker and a red seven have notes.
-- Pure Lua, so the shapes can be tested.

local Chip = require("src.chip")

local Effects = {}

-- Shapes: { seconds, level } points.
local SWISH = { { 0, 0.05 }, { 0.09, 0.6 }, { 0.14, 1 }, { 0.17, 0.5 }, { 0.22, 0 } }
local TAP = { { 0, 0.2 }, { 0.05, 1 }, { 0.10, 0 } }
local SNAP = { { 0, 1 }, { 0.03, 0.85 }, { 0.06, 0.4 }, { 0.10, 0 } }
local LIGHT = { { 0, 0.5 }, { 0.02, 0.4 }, { 0.09, 0 } }
local HEAVY = { { 0, 0.8 }, { 0.02, 1 }, { 0.06, 0.6 }, { 0.12, 0.2 }, { 0.18, 0 } }

-- Two bursts: a light one, then a heavy one.
local function daDum(at, gap)
    return { at, LIGHT }, { at + gap, HEAVY }
end

local function daDums(count, gap, period)
    local parts = {}
    for i = 0, count - 1 do
        local light, heavy = daDum(i * period, gap)
        table.insert(parts, light)
        table.insert(parts, heavy)
    end
    return parts
end

-- level: loudness of the finished effect. noise: list of { start, shape }.
-- notes: list of { start, seconds, hz, decay }.
-- rings: list of { start, hz, level, decay }. Coins and button clicks are
-- mechanical, so they do not go through the speaker.
Effects.LIST = {
    -- cards
    shuffle = { level = 0.30, noise = { { 0, SWISH } } },
    drop = { level = 0.20, noise = { { 0, TAP } } },
    flip = { level = 0.26, noise = { { 0, SNAP } } },
    fan = { level = 0.26, noise = { { 0, { { 0, 0.2 }, { 0.1, 0.7 }, { 0.3, 1 }, { 0.4, 0.8 }, { 0.46, 0 } } } } },
    discard = { level = 0.22, noise = { { 0, { { 0, 0.2 }, { 0.12, 1 }, { 0.16, 0.8 }, { 0.24, 0 } } } } },
    suspense = { level = 0.28, noise = daDums(1, 0.16, 1) },
    riffle = { level = 0.28, flutter = 0.5, noise = { { 0, { { 0, 0.8 }, { 0.5, 0.9 }, { 1.0, 1 }, { 1.06, 0 } } } } },
    -- buttons and money
    hold = { level = 0.42, noise = { { 0, { { 0, 1 }, { 0.03, 0.85 }, { 0.05, 0.55 }, { 0.08, 0.2 }, { 0.13, 0 } } } } },
    release = { level = 0.26, noise = { { 0, SNAP } } },
    error = { level = 0.30, noise = { { 0, SNAP }, { 0.12, SNAP } }, clock = 1500 },
    tick = { level = 0.14, noise = { { 0, { { 0, 1 }, { 0.025, 0 } } } } },
    click = { level = 0.10, dry = true, noise = { { 0, { { 0, 1 }, { 0.004, 0.3 }, { 0.02, 0 } } } } },
    coin = {
        level = 0.30, dry = true,
        noise = { { 0, { { 0, 0.5 }, { 0.03, 0 } } }, { 0.10, { { 0, 0.35 }, { 0.03, 0 } } }, { 0.24, { { 0, 0.6 }, { 0.05, 0 } } } },
        rings = {
            { 0, 5520, 0.5, 30 }, { 0, 3030, 0.4, 28 }, { 0.10, 5650, 0.35, 30 },
            { 0.24, 3030, 0.5, 22 }, { 0.24, 7450, 0.3, 26 },
        },
    },
    payout = {
        level = 0.24, dry = true,
        noise = { { 0, { { 0, 0.4 }, { 0.025, 0 } } } },
        rings = { { 0, 5650, 0.4, 45 }, { 0, 3420, 0.5, 40 }, { 0, 7450, 0.2, 50 } },
    },
    -- results
    win = { level = 0.34, noise = { { 0, HEAVY }, { 0.28, HEAVY }, { 0.56, HEAVY } } },
    doublewin = { level = 0.42, noise = daDums(4, 0.24, 0.80) },
    lose = {
        level = 0.62,
        noise = { { 0, {
            { 0, 0.4 }, { 0.04, 1 }, { 0.05, 0.66 }, { 0.07, 0.45 }, { 0.10, 0.68 }, { 0.11, 0.37 },
            { 0.14, 0.6 }, { 0.17, 0.34 }, { 0.22, 0.15 }, { 0.28, 0.11 }, { 0.36, 0.06 }, { 0.46, 0 },
        } } },
    },
    -- The extra joker waits for the three knocks of the win.
    joker = { level = 0.34, notes = { { 0.80, 0.10, 523, 10 }, { 0.89, 0.10, 659, 10 }, { 0.98, 0.10, 784, 10 }, { 1.07, 0.40, 1047, 6 } } },
    keep = { level = 0.34, notes = { { 0, 0.14, 659, 10 }, { 0.12, 0.40, 784, 6 } } },
    bigwin = { level = 0.46, flutter = 0.45, noise = { { 0, { { 0, 0.2 }, { 1.2, 0.5 }, { 2.95, 1 }, { 3.05, 0 } } } } },
}

-- The bet beeps one step higher for every mark: bet1 to bet5.
local BET_HZ = { 523, 587, 659, 698, 784 }
for bet, hz in ipairs(BET_HZ) do
    Effects.LIST["bet" .. bet] = { level = 0.32, notes = { { 0, 0.14, hz, 14 } } }
end

-- The channel of each effect; the ones not listed are on the "chip" channel.
-- Coins and buttons are not made by the chip, so they can sound together with
-- its noise. The extra joker comes with a win, a running count and button
-- presses, and none of them may cut it off.
Effects.CHANNELS = {
    click = "mechanical", coin = "mechanical", payout = "mechanical", tick = "mechanical",
    joker = "joker",
}

function Effects.seconds(recipe)
    local last = 0
    for _, part in ipairs(recipe.noise or {}) do
        last = math.max(last, part[1] + part[2][#part[2]][1])
    end
    for _, note in ipairs(recipe.notes or {}) do last = math.max(last, note[1] + note[2]) end
    for _, ring in ipairs(recipe.rings or {}) do last = math.max(last, ring[1] + 5 / ring[4]) end
    return last
end

function Effects.render(name, rate)
    local recipe = Effects.LIST[name]
    -- A short silence at the end lets the speaker filter ring out.
    local samples = Chip.silence(rate, Effects.seconds(recipe) + 0.01)
    for _, part in ipairs(recipe.noise or {}) do
        Chip.addNoise(samples, rate, part[1], part[2], { clock = recipe.clock, flutter = recipe.flutter })
    end
    for _, note in ipairs(recipe.notes or {}) do
        Chip.addPulse(samples, rate, note[1], note[2], note[3], { level = 1, decay = note[4] })
    end
    for _, ring in ipairs(recipe.rings or {}) do
        Chip.addRing(samples, rate, ring[1], ring[2], ring[3], ring[4])
    end
    if not recipe.dry then Chip.speaker(samples, rate) end
    return Chip.normalise(samples, recipe.level)
end

return Effects

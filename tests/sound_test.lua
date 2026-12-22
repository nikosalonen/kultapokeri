local T = require("tests.lib")
local FakeLove = require("tests.fake_love")
local Sound = require("src.sound")
local Effects = require("src.effects")
local test, eq, truthy = T.test, T.eq, T.truthy

local function withSound(fn)
    local fake = FakeLove.new()
    FakeLove.with(fake, function() fn(Sound.new(), fake) end)
end

test("sound: the extra joker plays to its end, whatever sounds with it", function()
    withSound(function(sound, fake)
        sound:play("win"); sound:play("joker")
        for _, other in ipairs({ "tick", "click", "coin", "payout", "win", "bigwin" }) do
            sound:play(other)
            eq(sound.effects.joker:isPlaying(), true, "after " .. other)
        end
        fake.now = Effects.seconds(Effects.LIST.joker) + 0.1
        eq(sound.effects.joker:isPlaying(), false, "ends")
    end)
end)

test("sound: the waiting tune lets the win and the extra joker finish first", function()
    withSound(function(sound, fake)
        sound:play("win"); sound:play("joker")
        fake.now = Effects.seconds(Effects.LIST.win) + 0.1
        eq(sound.effects.win:isPlaying(), false)
        sound:setMusic("waiting", 1)
        eq(sound.music:isPlaying(), false, "the joker still sounds")
        fake.now = Effects.seconds(Effects.LIST.joker) + 0.1
        sound:setMusic("waiting", 1)
        eq(sound.music:isPlaying(), true)
    end)
end)

test("sound: a new sound still cuts off the one before it on its own channel", function()
    withSound(function(sound)
        sound:play("coin"); sound:play("click")
        eq(sound.effects.coin:isPlaying(), false); eq(sound.effects.click:isPlaying(), true)
        sound:play("win"); sound:play("lose")
        eq(sound.effects.win:isPlaying(), false); truthy(sound.effects.click:isPlaying())
    end)
end)

test("sound: turning the sounds off silences every channel", function()
    withSound(function(sound)
        sound:play("win"); sound:play("joker"); sound:play("click")
        sound:setMuted(true)
        for name, source in pairs(sound.effects) do eq(source:isPlaying(), false, name) end
    end)
end)

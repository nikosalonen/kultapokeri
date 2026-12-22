local T = require("tests.lib")
local Themes = require("src.themes")
local Machines = require("src.machines")
local Layout = require("src.layout")
local data = require("src.sprite_data")
local test, eq, truthy = T.test, T.eq, T.truthy

local function letters(text) return #text:gsub("[\128-\191]", "") end

test("themes: both machines colour the same things", function()
    for _, part in ipairs({ "cabinet", "screen", "cards" }) do
        for name in pairs(Themes.kulta[part]) do truthy(Themes.jokeri[part][name], part .. " " .. name) end
        for name in pairs(Themes.jokeri[part]) do truthy(Themes.kulta[part][name], part .. " " .. name) end
    end
end)

test("themes: the machines do not look the same", function()
    truthy(Themes.kulta.cabinet.body ~= Themes.jokeri.cabinet.body)
    truthy(Themes.kulta.screen.background ~= Themes.jokeri.screen.background)
    truthy(Themes.kulta.cards.back ~= Themes.jokeri.cards.back)
end)

for _, id in ipairs({ "kulta", "jokeri" }) do
    test("themes: the printed rules of " .. id .. " fit their panel", function()
        local panel, height = Layout.fit(1120, 720).rulesPanel, Themes.RULES_TOP
        for _, line in ipairs(Themes[id].rules) do
            truthy(letters(line[1]) <= 15, line[1])
            height = height + Themes.ruleHeight(line)
        end
        truthy(height <= panel.h, height .. " pixels in " .. panel.h)
    end)

    test("themes: the rules of " .. id .. " name its own coins", function()
        local coins = Machines[id].coins
        local expected = "K " .. Machines.roundSum(Machines[id], coins.big) .. ", J " .. Machines.roundSum(Machines[id], coins.small)
        local found = false
        for _, line in ipairs(Themes[id].rules) do found = found or line[1] == expected end
        eq(found, true, expected)
    end)

    test("themes: the title of " .. id .. " has all its letters", function()
        for letter in Machines[id].title:gmatch(".") do truthy(data.title[letter], letter) end
    end)
end

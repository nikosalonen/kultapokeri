local T = require("tests.lib")
local font = require("src.font")
local Machines = require("src.machines")
local test, eq, truthy = T.test, T.eq, T.truthy

test("font: text width counts the gaps between letters, and Finnish letters once", function()
    eq(font.textWidth("AB", false), 11); eq(font.textWidth("ÄB", false), 11)
    eq(font.textWidth("AB", true), 17); eq(font.textWidth("", false), 0)
    eq(font.textWidth("€", false), 5)
end)

test("font: big amounts still fit the money boxes", function()
    eq(font.pick("10,00", 44), "wide"); eq(font.pick("100,00", 44), "normal")
    for _, cents in ipairs({ 0, 1000, 9980, 10000, 99980, 1000000 }) do
        local text = Machines.amount(Machines.jokeri, cents)
        truthy(font.textWidth(text, font.pick(text, 44) == "wide") <= 44, text)
    end
end)

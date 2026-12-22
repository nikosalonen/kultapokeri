local T = require("tests.lib")
local data = require("src.sprite_data")
local test, eq = T.test, T.eq

local function checkGrid(name, rows, allowed, width, height)
    test("sprite " .. name .. " is " .. width .. "x" .. height .. " with known colours", function()
        eq(#rows, height, "rows")
        for i, row in ipairs(rows) do
            eq(#row, width, "row " .. i .. " width")
            for c in row:gmatch(".") do
                T.truthy(c == "." or allowed[c], "row " .. i .. " colour '" .. c .. "'")
            end
        end
    end)
end

local mask = { ["#"] = true }
for _, suit in ipairs({ "h", "d", "c", "s" }) do
    checkGrid("pip " .. suit, data.pips[suit], mask, 7, 7)
    checkGrid("suit " .. suit, data.suits[suit], mask, 9, 10)
end
for _, name in ipairs({ "J", "Q", "K" }) do
    local seen = {}
    for _, suit in ipairs({ "h", "d", "c", "s" }) do
        local rows = data.faces[name][suit]
        checkGrid("face " .. name .. suit, rows, data.FACE_COLOURS, data.FACE_W, data.FACE_H)
        local drawing = table.concat(rows, "\n")
        local isNew = not seen[drawing]
        test("face " .. name .. suit .. " is unlike the suits before it", function() T.truthy(isNew) end)
        seen[drawing] = true
    end
end
checkGrid("joker", data.joker, data.FACE_COLOURS, data.JOKER_W, data.JOKER_H)
checkGrid("Jokeripokeri's joker", data.jokeriJoker, data.FACE_COLOURS, data.JOKER_W, data.JOKER_H)
test("sprite: Jokeripokeri's joker wears blue and yellow, and only the mouth is red", function()
    for i, row in ipairs(data.jokeriJoker) do
        T.truthy(not row:find("g"), "row " .. i .. " has green")
        T.truthy(i >= 10 and i <= 20 or not row:find("r"), "row " .. i .. " has red clothes")
    end
    local all = table.concat(data.jokeriJoker)
    T.truthy(all:find("b") and all:find("y"))
end)
checkGrid("coin MK", data.coinMk, mask, 10, 5)
for letter in ("JKULTAPOERI"):gmatch(".") do
    checkGrid("title " .. letter, data.title[letter], mask, #data.title[letter][1], data.TITLE_H)
end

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
    checkGrid("corner suit " .. suit, data.cornerSuits[suit], mask, 5, 5)
end
checkGrid("star", data.star, mask, 5, 5)
for _, name in ipairs({ "J", "Q", "K", "JOKER" }) do
    checkGrid("face " .. name, data.faces[name], data.FACE_COLOURS, data.FACE_W, data.FACE_H)
end

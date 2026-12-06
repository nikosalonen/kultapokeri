local T = require("tests.lib")
local Layout = require("src.layout")
local test, eq, truthy = T.test, T.eq, T.truthy

local function inside(rect, L, label)
    truthy(rect.x >= 0 and rect.y >= 0, label .. " starts on canvas")
    truthy(rect.x + rect.w <= L.w and rect.y + rect.h <= L.h, label .. " ends on canvas")
end

local function overlaps(a, b)
    return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

test("a wide window gets the 400x350 landscape machine", function()
    local L = Layout.fit(800, 700)
    eq(L.kind, "landscape")
    eq(L.w, 400); eq(L.h, 350)
end)

test("a tall phone screen gets the portrait machine", function()
    local L = Layout.fit(390, 844)
    eq(L.kind, "portrait")
    eq(L.w, Layout.PORTRAIT_W)
end)

test("portrait height follows the screen shape within limits", function()
    eq(Layout.fit(400, 640).h, math.floor(Layout.PORTRAIT_W * 640 / 400))
    eq(Layout.fit(390, 2000).h, Layout.PORTRAIT_MAX_H, "capped")
    eq(Layout.fit(500, 600).h, Layout.PORTRAIT_MIN_H, "at least the minimum")
end)

test("portrait has a coin button, landscape does not", function()
    truthy(Layout.fit(390, 844).buttons.coin, "portrait coin")
    eq(Layout.fit(800, 700).buttons.coin, nil)
end)

local sizes = { { 800, 700 }, { 1440, 900 }, { 844, 390 }, { 390, 844 }, { 360, 640 }, { 430, 932 }, { 768, 1024 } }
for _, size in ipairs(sizes) do
    local name = size[1] .. "x" .. size[2]
    test(name .. ": cards, counters and buttons fit on the canvas", function()
        local L = Layout.fit(size[1], size[2])
        for i = 1, 5 do
            inside({ x = L.cardX[i], y = L.cardY, w = Layout.CARD_W, h = Layout.CARD_H }, L, "card " .. i)
        end
        for i, box in ipairs(L.counters) do inside(box, L, "counter " .. i) end
        for id, button in pairs(L.buttons) do inside(button, L, "button " .. tostring(id)) end
    end)

    test(name .. ": buttons sit below the screen and do not overlap", function()
        local L = Layout.fit(size[1], size[2])
        local list = {}
        for id, button in pairs(L.buttons) do
            truthy(button.y >= L.screenH, "button " .. tostring(id) .. " below screen")
            table.insert(list, { id = id, rect = button })
        end
        for a = 1, #list do
            for b = a + 1, #list do
                truthy(not overlaps(list[a].rect, list[b].rect),
                    tostring(list[a].id) .. " overlaps " .. tostring(list[b].id))
            end
        end
    end)

    test(name .. ": the machine fills the window at a scale of at least 1", function()
        local L = Layout.fit(size[1], size[2])
        truthy(math.min(size[1] / L.w, size[2] / L.h) >= 0.99, "scale")
    end)
end

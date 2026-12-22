local T = require("tests.lib")
local Layout = require("src.layout")
local Picture = require("src.picture")
local Settings = require("src.settings")
local test, eq, truthy = T.test, T.eq, T.truthy

local function inside(rect, outer, label)
    local x, y = outer.x or 0, outer.y or 0
    truthy(rect.x >= x and rect.y >= y, label .. " starts inside")
    truthy(rect.x + rect.w <= x + outer.w and rect.y + rect.h <= y + outer.h, label .. " ends inside")
end

local function overlaps(a, b)
    return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

test("a wide window gets the landscape machine", function()
    local L = Layout.fit(1120, 720)
    eq(L.kind, "landscape")
    eq(L.w, 560); eq(L.h, 360)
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

test("cards, pay table and strips fit in the picture without touching", function()
    for slot = 1, 5 do
        inside({ x = Picture.cardX(slot), y = Picture.CARD_Y, w = Picture.CARD_W, h = Picture.CARD_H },
            { w = Picture.W, h = Picture.STRIP_Y }, "card " .. slot)
    end
    truthy(Picture.DECK_Y >= Picture.TOP_H, "deck below the top strip")
    truthy(Picture.DECK_Y + Picture.CARD_H <= Picture.CARD_Y, "deck above the cards")
    truthy(Picture.PAY_Y + 8 * Picture.PAY_ROW_H <= Picture.CARD_Y, "pay table above the cards")
    truthy(Picture.DECK_X + Picture.CARD_W < Picture.PAY_X, "deck left of the pay table")
    eq(Picture.STRIP_Y + Picture.STRIP_H, Picture.H, "strip ends the picture")
end)

local sizes = { { 1120, 720 }, { 1440, 900 }, { 800, 700 }, { 844, 390 }, { 390, 844 }, { 390, 664 },
    { 360, 640 }, { 430, 932 }, { 768, 1024 }, { 320, 400 } }
for i = 1, #sizes * 2 do
    local size, bare = sizes[(i - 1) % #sizes + 1], i > #sizes
    local name = size[1] .. "x" .. size[2] .. (bare and " without the cabinet" or "")
    test(name .. ": every part fits on the canvas", function()
        local L = Layout.fit(size[1], size[2], bare)
        inside({ x = L.picture.x, y = L.picture.y, w = Picture.W, h = Picture.H }, L.glass, "picture")
        for _, part in ipairs({ "glass", "header", "banner", "payPanel", "emblem", "rulesPanel", "lower" }) do
            if L[part] then inside(L[part], L, part) end
        end
        for id, button in pairs(L.buttons) do inside(button, L, "button " .. tostring(id)) end
        if L.lower then truthy(L.lower.h >= 0, "lower cabinet height") end
    end)

    test(name .. ": all 14 buttons are there, clear of the screen and each other", function()
        local L = Layout.fit(size[1], size[2], bare)
        local list = { { id = "screen", rect = L.glass } }
        if not bare then
            table.insert(list, { id = "banner", rect = L.banner })
            table.insert(list, { id = "header", rect = L.header })
        end
        local others = #list
        for id, button in pairs(L.buttons) do table.insert(list, { id = id, rect = button }) end
        eq(#list, others + 14, "count")
        for a = 1, #list do
            for b = a + 1, #list do
                truthy(not overlaps(list[a].rect, list[b].rect),
                    tostring(list[a].id) .. " overlaps " .. tostring(list[b].id))
            end
        end
    end)
end

test("buttons on a phone held upright are big enough for a thumb", function()
    for _, size in ipairs({ { 390, 844 }, { 390, 664 }, { 360, 640 } }) do
        for _, bare in ipairs({ false, true }) do
            local L = Layout.fit(size[1], size[2], bare)
            local scale = math.min(size[1] / L.w, size[2] / L.h)
            for id, button in pairs(L.buttons) do
                truthy(button.w * scale >= 44 and button.h * scale >= 38, "button " .. tostring(id))
            end
        end
    end
end)

test("hiding the cabinet makes the screen bigger, or at least not smaller", function()
    for _, size in ipairs(sizes) do
        local function scale(bare)
            local L = Layout.fit(size[1], size[2], bare)
            return math.min(size[1] / L.w, size[2] / L.h)
        end
        truthy(scale(true) >= scale(false), size[1] .. "x" .. size[2])
    end
    local L, bare = Layout.fit(1120, 720), Layout.fit(1120, 720, true)
    truthy(720 / bare.h > 1.15 * 720 / L.h, "clearly bigger on a computer")
end)

test("the rows of the settings panel are inside the picture, apart, and big enough to tap", function()
    local bottom = 0
    for i = 1, #Settings.ROWS do
        local row = Picture.settingsRow(i)
        truthy(row.x >= 0 and row.x + row.w <= Picture.W, "row " .. i .. " sideways")
        truthy(row.y >= bottom and row.y + row.h <= Picture.H, "row " .. i .. " up and down")
        truthy(row.h >= 30, "row " .. i .. " height")
        bottom = row.y + row.h
    end
end)

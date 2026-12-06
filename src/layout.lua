-- Where everything goes on the machine, in virtual canvas pixels.
-- Pure Lua so it can be tested without LÖVE.
--
-- "landscape" is the original 400x350 machine for computers and phones held
-- sideways. "portrait" is a narrower, taller machine for phones held upright:
-- it is 288 px wide so it scales up more, it grows taller to fill the screen,
-- and it has bigger touch buttons plus a coin button.

local Layout = {}

Layout.PORTRAIT_W = 288
Layout.PORTRAIT_MIN_H = 402
Layout.PORTRAIT_MAX_H = 620
Layout.CARD_W, Layout.CARD_H = 51, 71   -- same as src/sprites.lua

local PAYTABLE_H = 86   -- 8 rows of 10 px plus padding

local function landscape()
    local L = {
        kind = "landscape", w = 400, h = 350, screenH = 300,
        titleY = 4,
        pay = { x = 70, y = 24, w = 260, rowH = 10 },
        cardY = 114, holdLabelY = 188, messageY = 205,
        bottomY = 266, historyLabelX = 20, historyX = 90,
        hints = true,
        cardX = {}, counters = {}, buttons = {},
    }
    for i = 1, 5 do L.cardX[i] = 50 + (i - 1) * 62 end
    for i = 1, 3 do L.counters[i] = { x = 12 + (i - 1) * 129, y = 222, w = 118, h = 38 } end

    local buttonY, buttonH = 305, 22
    L.buttons.left = { x = 4, y = buttonY, w = 42, h = buttonH }
    for i = 1, 5 do L.buttons[i] = { x = L.cardX[i], y = buttonY, w = Layout.CARD_W, h = buttonH } end
    L.buttons.right = { x = 354, y = buttonY, w = 42, h = buttonH }
    L.hintY = buttonY + buttonH + 4
    return L
end

-- height is between PORTRAIT_MIN_H and PORTRAIT_MAX_H. Height above the
-- minimum is shared out: 60% as gaps on the screen, the rest to the buttons.
local function portrait(height)
    local extra = height - Layout.PORTRAIT_MIN_H
    local gap = math.floor(extra * 0.6 / 5)
    local half = math.floor(gap / 2)

    local L = {
        kind = "portrait", w = Layout.PORTRAIT_W, h = height,
        historyLabelX = 8, historyX = 72,
        hints = false,
        cardX = {}, counters = {}, buttons = {},
    }
    L.titleY = 6 + half
    L.pay = { x = 14, y = L.titleY + 20 + half, w = 260, rowH = 10 }
    L.cardY = L.pay.y + PAYTABLE_H + 8 + gap
    L.holdLabelY = L.cardY + 74
    L.messageY = L.cardY + 90
    local counterY = L.cardY + 106 + gap
    L.bottomY = counterY + 42 + gap
    L.screenH = L.bottomY + 34 + gap

    for i = 1, 5 do L.cardX[i] = 3 + (i - 1) * 58 end
    for i = 1, 3 do L.counters[i] = { x = 5 + (i - 1) * 94, y = counterY, w = 90, h = 38 } end

    local panelExtra = extra - 5 * gap
    local holdH = math.min(30 + math.floor(panelExtra * 0.35), 48)
    local mainH = math.min(40 + math.floor(panelExtra * 0.35), 60)
    local spare = height - L.screenH - holdH - mainH
    local holdY = L.screenH + math.floor(spare * 0.3)
    local mainY = holdY + holdH + math.floor(spare * 0.25)

    for i = 1, 5 do L.buttons[i] = { x = L.cardX[i], y = holdY, w = Layout.CARD_W, h = holdH } end
    L.buttons.left = { x = 5, y = mainY, w = 90, h = mainH }
    L.buttons.coin = { x = 99, y = mainY, w = 90, h = mainH }
    L.buttons.right = { x = 193, y = mainY, w = 90, h = mainH }
    return L
end

-- Picks the layout for a window of viewW x viewH (any units).
function Layout.fit(viewW, viewH)
    if viewW >= viewH * 0.85 then
        return landscape()
    end
    local height = math.floor(Layout.PORTRAIT_W * viewH / viewW)
    height = math.max(Layout.PORTRAIT_MIN_H, math.min(Layout.PORTRAIT_MAX_H, height))
    return portrait(height)
end

return Layout

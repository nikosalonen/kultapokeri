-- Builds every card image once at startup from the pixel grids in sprite_data.
local data = require("src.sprite_data")
local poker = require("src.poker")

local M = {}

M.CARD_W, M.CARD_H = 51, 71
M.MINI_W, M.MINI_H = 17, 23

local RED = { 0.84, 0.04, 0.04 }
local BLACK = { 0.08, 0.08, 0.10 }
M.SUIT_COLOURS = { h = RED, d = RED, c = BLACK, s = BLACK }

local CLOTHING = {
    red = { c = { 0.80, 0.08, 0.08 }, d = { 0.50, 0.02, 0.02 } },
    blue = { c = { 0.10, 0.25, 0.80 }, d = { 0.03, 0.10, 0.45 } },
}

local FACE_FILL = { 1.00, 0.97, 0.84 }
local GOLD = { 0.95, 0.72, 0.10 }
local RANK_TEXT = { [11] = "J", [12] = "Q", [13] = "K", [14] = "A" }
local FACE_NAME = { [11] = "J", [12] = "Q", [13] = "K" }

function M.rankText(rank)
    return RANK_TEXT[rank] or tostring(rank)
end

function M.key(card)
    return card.joker and "JO" or (card.rank .. card.suit)
end

local function toImage(imageData)
    local image = love.graphics.newImage(imageData)
    image:setFilter("nearest", "nearest")
    return image
end

local function gridImage(rows, colourOf)
    local height, width = #rows, #rows[1]
    local pixels = love.image.newImageData(width, height)
    for y = 1, height do
        for x = 1, width do
            local colour = colourOf(rows[y]:sub(x, x))
            if colour then
                pixels:setPixel(x - 1, y - 1, colour[1], colour[2], colour[3], 1)
            end
        end
    end
    return toImage(pixels)
end

local WHITE = { 1, 1, 1 }
local function maskImage(rows)
    return gridImage(rows, function(c) return c == "#" and WHITE or nil end)
end

local function faceImage(rows, clothing)
    return gridImage(rows, function(c)
        if c == "." then return nil end
        if clothing and clothing[c] then return clothing[c] end
        return data.FACE_COLOURS[c]
    end)
end

-- Rounded card outline. kind is "face" (white) or "back" (red lattice).
local function cardShape(width, height, kind)
    local radius = 3
    local function inside(x, y)
        if x < 0 or y < 0 or x >= width or y >= height then return false end
        local cx = math.max(radius, math.min(width - 1 - radius, x))
        local cy = math.max(radius, math.min(height - 1 - radius, y))
        local dx, dy = x - cx, y - cy
        return dx * dx + dy * dy <= radius * radius + 2.4
    end

    local pixels = love.image.newImageData(width, height)
    for y = 0, height - 1 do
        for x = 0, width - 1 do
            if inside(x, y) then
                local edge = not (inside(x - 1, y) and inside(x + 1, y) and inside(x, y - 1) and inside(x, y + 1))
                local r, g, b = 0.98, 0.98, 0.95
                if edge then
                    r, g, b = 0.22, 0.22, 0.28
                elseif kind == "back" then
                    local margin = math.min(x, y, width - 1 - x, height - 1 - y)
                    if margin == 3 then
                        r, g, b = 0.45, 0.00, 0.00
                    elseif margin > 3 then
                        local lattice = (x + y) % 5 == 0 or (x - y) % 5 == 0
                        if lattice then
                            r, g, b = 1.00, 0.55, 0.45
                        else
                            r, g, b = 0.70, 0.04, 0.04
                        end
                    end
                end
                pixels:setPixel(x, y, r, g, b, 1)
            end
        end
    end
    return pixels
end

-- Pip centres for number cards (card is 51x71, centre 25,35).
local L, MID, R = 15, 25, 35
local PIP_LAYOUTS = {
    [2] = { { MID, 14 }, { MID, 56 } },
    [3] = { { MID, 14 }, { MID, 35 }, { MID, 56 } },
    [4] = { { L, 14 }, { R, 14 }, { L, 56 }, { R, 56 } },
    [5] = { { L, 14 }, { R, 14 }, { MID, 35 }, { L, 56 }, { R, 56 } },
    [6] = { { L, 14 }, { R, 14 }, { L, 35 }, { R, 35 }, { L, 56 }, { R, 56 } },
    [7] = { { L, 14 }, { R, 14 }, { MID, 24 }, { L, 35 }, { R, 35 }, { L, 56 }, { R, 56 } },
    [8] = { { L, 14 }, { R, 14 }, { MID, 24 }, { L, 35 }, { R, 35 }, { MID, 46 }, { L, 56 }, { R, 56 } },
    [9] = { { L, 14 }, { R, 14 }, { L, 28 }, { R, 28 }, { MID, 35 }, { L, 42 }, { R, 42 }, { L, 56 }, { R, 56 } },
    [10] = { { L, 14 }, { R, 14 }, { MID, 21 }, { L, 28 }, { R, 28 }, { L, 42 }, { R, 42 }, { MID, 49 }, { L, 56 }, { R, 56 } },
}

local function pixelFrame(x, y, w, h)
    love.graphics.rectangle("fill", x, y, w, 1)
    love.graphics.rectangle("fill", x, y + h - 1, w, 1)
    love.graphics.rectangle("fill", x, y, 1, h)
    love.graphics.rectangle("fill", x + w - 1, y, 1, h)
end

local function drawPortrait(art, suitColour, cornerSuit)
    love.graphics.setColor(FACE_FILL)
    love.graphics.rectangle("fill", 12, 17, 27, 37)
    love.graphics.setColor(suitColour)
    pixelFrame(12, 17, 27, 37)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(art, 14, 25)
    if cornerSuit then
        love.graphics.setColor(suitColour)
        love.graphics.draw(cornerSuit, 14, 19)
    end
end

local function renderCard(card, ctx)
    local W, H = M.CARD_W, M.CARD_H
    local canvas = love.graphics.newCanvas(W, H)
    love.graphics.push("all")
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.origin()
    love.graphics.setFont(ctx.font)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(ctx.faceBase, 0, 0)

    if card.joker then
        love.graphics.setColor(RED)
        love.graphics.draw(ctx.star, 3, 3)
        love.graphics.draw(ctx.star, W - 3, H - 3, math.pi)
        local letters = { "J", "O", "K", "E", "R", "I" }
        for i, letter in ipairs(letters) do
            love.graphics.print(letter, 3, 9 + (i - 1) * 8)
            love.graphics.print(letter, W - 3, H - 9 - (i - 1) * 8, math.pi)
        end
        drawPortrait(ctx.joker, GOLD, nil)
    else
        local colour = M.SUIT_COLOURS[card.suit]
        local text = M.rankText(card.rank)
        local cornerSuit = ctx.corner[card.suit]
        love.graphics.setColor(colour)
        love.graphics.print(text, 3, 2)
        love.graphics.draw(cornerSuit, 3, 12)
        love.graphics.print(text, W - 3, H - 2, math.pi)
        love.graphics.draw(cornerSuit, W - 3, H - 12, math.pi)

        local pip = ctx.pip[card.suit]
        if card.rank <= 10 then
            for _, centre in ipairs(PIP_LAYOUTS[card.rank]) do
                local cx, cy = centre[1], centre[2]
                if cy > 35 then
                    love.graphics.draw(pip, cx - 3, cy + 4, 0, 1, -1)
                else
                    love.graphics.draw(pip, cx - 3, cy - 3)
                end
            end
        elseif card.rank == 14 then
            love.graphics.draw(pip, 15, 25, 0, 3, 3)
        else
            local clothing = (card.suit == "h" or card.suit == "d") and "red" or "blue"
            drawPortrait(ctx.faces[clothing][FACE_NAME[card.rank]], colour, cornerSuit)
        end
    end

    love.graphics.pop()
    return canvas
end

local function renderMini(card, ctx)
    local canvas = love.graphics.newCanvas(M.MINI_W, M.MINI_H)
    love.graphics.push("all")
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.origin()
    love.graphics.setFont(ctx.font)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(ctx.miniBase, 0, 0)
    if card.joker then
        love.graphics.setColor(RED)
        love.graphics.draw(ctx.star, 4, 7, 0, 2, 2)
    else
        love.graphics.setColor(M.SUIT_COLOURS[card.suit])
        love.graphics.print(M.rankText(card.rank), 2, 1)
        love.graphics.draw(ctx.pip[card.suit], 5, 12)
    end
    love.graphics.pop()
    return canvas
end

-- Returns { cards = {key -> image}, minis = {key -> image}, back = image }.
function M.build(font)
    local ctx = { font = font, pip = {}, corner = {}, faces = {} }
    for _, suit in ipairs(poker.SUITS) do
        ctx.pip[suit] = maskImage(data.pips[suit])
        ctx.corner[suit] = maskImage(data.cornerSuits[suit])
    end
    ctx.star = maskImage(data.star)
    for colourName, clothing in pairs(CLOTHING) do
        ctx.faces[colourName] = {}
        for _, name in ipairs({ "J", "Q", "K" }) do
            ctx.faces[colourName][name] = faceImage(data.faces[name], clothing)
        end
    end
    ctx.joker = faceImage(data.faces.JOKER, nil)
    ctx.faceBase = toImage(cardShape(M.CARD_W, M.CARD_H, "face"))
    ctx.miniBase = toImage(cardShape(M.MINI_W, M.MINI_H, "face"))

    local sprites = { cards = {}, minis = {}, back = toImage(cardShape(M.CARD_W, M.CARD_H, "back")) }
    for _, card in ipairs(poker.newDeck(true)) do
        local key = M.key(card)
        sprites.cards[key] = renderCard(card, ctx)
        sprites.minis[key] = renderMini(card, ctx)
    end
    return sprites
end

return M

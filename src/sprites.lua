-- Builds every card image once at startup from the pixel grids in sprite_data.
local data = require("src.sprite_data")
local poker = require("src.poker")
local Picture = require("src.picture")
local Machines = require("src.machines")
local Themes = require("src.themes")

local M = {}

M.CARD_W, M.CARD_H = Picture.CARD_W, Picture.CARD_H

local RED = { 0.84, 0.05, 0.12 }
local BLACK = { 0.06, 0.06, 0.09 }
M.SUIT_COLOURS = { h = RED, d = RED, c = BLACK, s = BLACK }

local PAPER = { 0.97, 0.97, 0.98 }
local PANEL = { 0.97, 0.94, 0.62 }

-- The pale yellow panel in the middle of every card.
local PANEL_X, PANEL_Y, PANEL_W, PANEL_H = 13, 20, 25, 46

local RANK_TEXT = { [11] = "J", [12] = "Q", [13] = "K", [14] = "A" }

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

local function colourImage(rows)
    return gridImage(rows, function(c) return data.FACE_COLOURS[c] end)
end

-- Fills a rounded card shape. colourAt(x, y, margin) gives the colour of a
-- pixel; margin is its distance from the nearest edge.
local function cardShape(colourAt)
    local width, height, radius = M.CARD_W, M.CARD_H, 4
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
                local margin = math.min(x, y, width - 1 - x, height - 1 - y)
                local colour = edge and { 0.45, 0.45, 0.50 } or colourAt(x, y, margin)
                pixels:setPixel(x, y, colour[1], colour[2], colour[3], 1)
            end
        end
    end
    return pixels
end

-- The back: white border, thin coloured frame, a band of white triangles, and a
-- light window in the middle with a coloured diamond.
local function backColour(x, y, margin, colours)
    if margin < 4 or margin == 5 then return PAPER end
    if margin == 4 or margin == 6 then return colours.back end
    local dx, dy = math.abs(x - (M.CARD_W - 1) / 2), math.abs(y - (M.CARD_H - 1) / 2)
    if dx <= 9 and dy <= 18 then
        if dx > 8 or dy > 17 then return PAPER end
        if dx > 7 or dy > 16 then return colours.back end
        local diamond = dx / 5 + dy / 8.5
        if diamond <= 1 and diamond > 0.35 then return colours.back end
        return { 0.86, 0.84, 0.88 }
    end
    if (x + y) % 11 == 0 or (x - y) % 11 == 0 then return colours.backLines end
    return colours.back
end

-- Pip centres. The panel's middle is 25, 42.5.
local L, MID, R = 18, 25, 32
local TOP, UPPER, LOWER, BOTTOM = 26, 37, 48, 59
local CENTRE = 42
local PIP_LAYOUTS = {
    [2] = { { MID, TOP }, { MID, BOTTOM } },
    [3] = { { MID, TOP }, { MID, CENTRE }, { MID, BOTTOM } },
    [4] = { { L, TOP }, { R, TOP }, { L, BOTTOM }, { R, BOTTOM } },
    [5] = { { L, TOP }, { R, TOP }, { MID, CENTRE }, { L, BOTTOM }, { R, BOTTOM } },
    [6] = { { L, TOP }, { R, TOP }, { L, CENTRE }, { R, CENTRE }, { L, BOTTOM }, { R, BOTTOM } },
    [7] = { { L, TOP }, { R, TOP }, { MID, 34 }, { L, CENTRE }, { R, CENTRE }, { L, BOTTOM }, { R, BOTTOM } },
    [8] = { { L, TOP }, { R, TOP }, { MID, 34 }, { L, CENTRE }, { R, CENTRE }, { MID, 51 }, { L, BOTTOM }, { R, BOTTOM } },
    [9] = { { L, TOP }, { R, TOP }, { L, UPPER }, { R, UPPER }, { MID, CENTRE },
            { L, LOWER }, { R, LOWER }, { L, BOTTOM }, { R, BOTTOM } },
    [10] = { { L, TOP }, { R, TOP }, { MID, 31 }, { L, UPPER }, { R, UPPER },
             { L, LOWER }, { R, LOWER }, { MID, 54 }, { L, BOTTOM }, { R, BOTTOM } },
    [14] = { { MID, CENTRE } },
}

local function drawPips(rank, pip)
    for _, centre in ipairs(PIP_LAYOUTS[rank]) do
        local cx, cy = centre[1], centre[2]
        if cy > CENTRE then
            love.graphics.draw(pip, cx - 3, cy + 4, 0, 1, -1)   -- upside down
        else
            love.graphics.draw(pip, cx - 3, cy - 3)
        end
    end
end

-- The same corner is drawn twice: at the top left, and upside down at the
-- bottom right.
local function drawCorners(drawCorner)
    drawCorner()
    love.graphics.push()
    love.graphics.translate(M.CARD_W, M.CARD_H)
    love.graphics.rotate(math.pi)
    drawCorner()
    love.graphics.pop()
end

local function drawPanel()
    love.graphics.setColor(0.10, 0.10, 0.12)
    love.graphics.rectangle("fill", PANEL_X, PANEL_Y, PANEL_W, PANEL_H)
    love.graphics.setColor(PANEL)
    love.graphics.rectangle("fill", PANEL_X + 1, PANEL_Y + 1, PANEL_W - 2, PANEL_H - 2)
end

-- colours: the machine's card colours. Only the joker needs them.
local function renderCard(card, ctx, colours)
    local canvas = love.graphics.newCanvas(M.CARD_W, M.CARD_H)
    canvas:setFilter("nearest", "nearest")
    love.graphics.push("all")
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.origin()
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(ctx.face, 0, 0)
    drawPanel()

    if card.joker then
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(ctx.jokers[colours.joker], PANEL_X + 2, PANEL_Y + 1)
        love.graphics.setFont(ctx.font)
        drawCorners(function()
            for i, letter in ipairs({ "J", "O", "K", "E", "R", "I" }) do
                love.graphics.setColor(colours.jokerLetters[(i - 1) % 2 + 1])
                love.graphics.print(letter, 5, 4 + (i - 1) * 9)
            end
        end)
    else
        local colour, text = M.SUIT_COLOURS[card.suit], M.rankText(card.rank)
        love.graphics.setFont(ctx.wideFont)
        drawCorners(function()
            love.graphics.setColor(colour)
            if card.rank == 10 then
                -- A narrow 1, so that 10 fits in the corner.
                love.graphics.rectangle("fill", 4, 5, 2, 14)
                love.graphics.print("0", 8, 3, 0, 1, 2)
            else
                love.graphics.print(text, 3, 3, 0, 1, 2)
            end
            love.graphics.draw(ctx.suits[card.suit], 3, 21)
        end)

        local face = ctx.faces[text] and ctx.faces[text][card.suit]
        if face then
            love.graphics.setColor(1, 1, 1)
            love.graphics.draw(face, PANEL_X + 2, PANEL_Y + 1)
            love.graphics.draw(face, PANEL_X + 2 + data.FACE_W, PANEL_Y + 1 + 2 * data.FACE_H, math.pi)
        else
            love.graphics.setColor(colour)
            drawPips(card.rank, ctx.pips[card.suit])
        end
    end

    love.graphics.pop()
    return canvas
end

local function renderTitle(text)
    local width = 0
    for letter in text:gmatch(".") do width = width + #data.title[letter][1] + 1 end
    local pixels = love.image.newImageData(width - 1, data.TITLE_H)
    local left = 0
    for letter in text:gmatch(".") do
        local rows = data.title[letter]
        for y, row in ipairs(rows) do
            for x = 1, #row do
                if row:sub(x, x) == "#" then pixels:setPixel(left + x - 1, y - 1, 1, 1, 1, 1) end
            end
        end
        left = left + #rows[1] + 1
    end
    return toImage(pixels)
end

-- Returns the images of each machine: { kulta = set, jokeri = set }, where a set
-- is { cards = {key -> image}, back, suits, coinMk, title }. The machines share
-- every card except the joker. Everything except the cards and the back is
-- white, to be tinted when drawn.
function M.build(font, wideFont)
    local ctx = { font = font, wideFont = wideFont, pips = {}, suits = {}, faces = {}, jokers = {} }
    for _, suit in ipairs(poker.SUITS) do
        ctx.pips[suit] = maskImage(data.pips[suit])
        ctx.suits[suit] = maskImage(data.suits[suit])
    end
    for rank, suits in pairs(data.faces) do
        ctx.faces[rank] = {}
        for suit, rows in pairs(suits) do ctx.faces[rank][suit] = colourImage(rows) end
    end
    ctx.face = toImage(cardShape(function() return PAPER end))

    local shared, coinMk = {}, maskImage(data.coinMk)
    for _, card in ipairs(poker.newDeck(0)) do shared[M.key(card)] = renderCard(card, ctx) end

    local sets = {}
    for _, id in ipairs({ "kulta", "jokeri" }) do
        local colours, joker = Themes[id].cards, { joker = true }
        ctx.jokers[colours.joker] = colourImage(data[colours.joker])
        local cards = { [M.key(joker)] = renderCard(joker, ctx, colours) }
        for key, image in pairs(shared) do cards[key] = image end
        sets[id] = {
            cards = cards,
            back = toImage(cardShape(function(x, y, margin) return backColour(x, y, margin, colours) end)),
            suits = ctx.suits,
            coinMk = coinMk,
            title = renderTitle(Machines[id].title),
        }
    end
    return sets
end

return M

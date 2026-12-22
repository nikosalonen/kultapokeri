-- Draws the CRT picture: the top strip, deck, pay table, cards and bottom
-- strip. It only shows the values in `view`, which src/ui.lua fills in.

local poker = require("src.poker")
local Picture = require("src.picture")
local Sprites = require("src.sprites")

local Screen = {}
Screen.__index = Screen

local C = {
    black = { 0.02, 0.02, 0.03 },
    grey = { 0.68, 0.72, 0.74 },
    blue = { 0.13, 0.22, 0.74 },
    blueEdge = { 0.58, 0.80, 0.98 },
    white = { 1.00, 1.00, 1.00 },
    yellow = { 0.96, 0.90, 0.36 },
    coin = { 0.93, 0.88, 0.28 },
    coinEdge = { 0.62, 0.56, 0.12 },
    green = { 0.30, 0.66, 0.26 },
    cyan = { 0.42, 0.90, 0.92 },
    teal = { 0.10, 0.48, 0.56 },
    violet = { 0.76, 0.52, 0.95 },
    darkViolet = { 0.32, 0.12, 0.56 },
}

local CONGRATULATION_COLOURS = { { 0.80, 0.40, 1.00 }, { 0.35, 0.95, 0.35 } }

function Screen.new(sprites, font, wideFont)
    return setmetatable({ sprites = sprites, font = font, wideFont = wideFont }, Screen)
end

function Screen:text(text, x, y, colour, font, scale)
    love.graphics.setFont(font or self.wideFont)
    love.graphics.setColor(colour)
    love.graphics.print(text, math.floor(x), math.floor(y), 0, scale or 1, scale or 1)
end

function Screen:rightText(text, right, y, colour, font)
    self:text(text, right - (font or self.wideFont):getWidth(text), y, colour, font)
end

function Screen:centredText(text, cx, y, colour, font, scale)
    self:text(text, cx - (font or self.wideFont):getWidth(text) * (scale or 1) / 2, y, colour, font, scale)
end

local function box(x, y, w, h, fill, edge)
    love.graphics.setColor(edge)
    love.graphics.rectangle("fill", x, y, w, h)
    love.graphics.setColor(fill)
    love.graphics.rectangle("fill", x + 1, y + 1, w - 2, h - 2)
end

-- x, y: where the picture's top left corner goes on the canvas.
function Screen:draw(view, x, y)
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.setScissor(x, y, Picture.W, Picture.H)
    love.graphics.setColor(C.black)
    love.graphics.rectangle("fill", 0, 0, Picture.W, Picture.H)

    if view.payTableVisible then self:drawPayTable(view) end
    self:drawCards(view.dealer)
    self:drawTopStrip(view)
    self:drawBottomStrip(view)
    if view.congratulation then self:drawCongratulation(view) end
    self:drawCorners()

    love.graphics.setScissor()
    love.graphics.pop()
end

function Screen:drawTopStrip(view)
    love.graphics.setColor(C.grey)
    love.graphics.rectangle("fill", 0, 0, Picture.W, Picture.TOP_H)

    local function moneyBox(x, w, label, amount)
        box(x, 5, w, 15, C.blue, C.blueEdge)
        self:text(label, x + 4, 8, C.white, self.font)
        self:rightText("MK", x + w - 4, 8, C.white, self.font)
        self:rightText(tostring(amount), x + w - 19, 8, C.white)
    end
    moneyBox(10, 94, "PELIT", view.pelit)
    moneyBox(210, 100, "VOITOT", view.voitot)

    self:text("PANOS", 116, 8, C.blue)
    local cx, cy, radius = 180, 12, 11
    love.graphics.setColor(C.coinEdge)
    love.graphics.circle("fill", cx, cy, radius, 24)
    love.graphics.setColor(C.coin)
    love.graphics.circle("fill", cx, cy, radius - 1, 24)
    self:centredText(tostring(view.bet), cx + 1, cy - 9, C.black)
    love.graphics.setColor(C.black)
    love.graphics.draw(self.sprites.coinMk, cx - 5, cy + 2)
end

function Screen:drawPayTable(view)
    local x, right = Picture.PAY_X, Picture.PAY_X + Picture.PAY_W
    for i, entry in ipairs(poker.PAYTABLE) do
        local y = Picture.PAY_Y + (i - 1) * Picture.PAY_ROW_H
        local colour = C.yellow
        if entry.id == view.highlight then
            love.graphics.setColor(C.green)
            love.graphics.rectangle("fill", x - 2, y, Picture.PAY_W + 4, Picture.PAY_ROW_H)
            colour = C.white
        end
        self:text(entry.name, x, y + 1, colour)
        self:rightText("MK", right, y + 1, colour)
        self:rightText(entry.pays[view.bet] and tostring(entry.pays[view.bet]) or "-", right - 25, y + 1, colour)
    end
end

function Screen:drawImage(image, x, y)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(image, math.floor(x + 0.5), math.floor(y + 0.5))
end

function Screen:drawCards(dealer)
    local back = self.sprites.back
    for slot = 1, 5 do
        local card = dealer.slots[slot]
        if card then
            local x = Picture.cardX(slot)
            if card.card and (not card.back or card.drop > 0) then
                self:drawImage(self.sprites.cards[Sprites.key(card.card)], x, Picture.CARD_Y)
            end
            if card.back then self:drawImage(back, x, Picture.CARD_Y + card.drop) end
        end
    end
    local function drawFlyers(under)
        for _, flyer in ipairs(dealer.flyers) do
            if (flyer.under or false) == under then self:drawImage(back, flyer.x, flyer.y) end
        end
    end
    drawFlyers(true)
    if dealer.deck.visible then self:drawImage(back, dealer.deck.x, dealer.deck.y) end
    drawFlyers(false)
end

function Screen:drawBottomStrip(view)
    local y, strip = Picture.STRIP_Y, view.strip
    love.graphics.setColor(strip.amount and C.violet or C.grey)
    love.graphics.rectangle("fill", 0, y, Picture.W, Picture.STRIP_H)

    if strip.amount then
        self:text(strip.left, 12, y + 7, C.darkViolet)
        local boxX = 14 + self.wideFont:getWidth(strip.left) + 4
        box(boxX, y + 3, 40, 16, C.blue, C.blueEdge)
        self:centredText(tostring(strip.amount), boxX + 20, y + 7, C.white)
        self:text("MK", boxX + 45, y + 7, C.darkViolet)
        if strip.right then self:rightText(strip.right, Picture.W - 14, y + 7, C.darkViolet) end
    elseif strip.message then
        self:centredText(strip.message, Picture.W / 2, y + 7, C.blue)
    elseif view.held then
        for slot = 1, 5 do
            if view.held[slot] then
                local x = Picture.cardX(slot)
                love.graphics.setColor(C.cyan)
                love.graphics.rectangle("fill", x, y + 4, Picture.CARD_W, 14)
                self:centredText("VALITTU", x + Picture.CARD_W / 2 + 1, y + 7, C.teal, self.font)
            end
        end
    end
end

function Screen:drawCongratulation(view)
    local colour = CONGRATULATION_COLOURS[math.floor(view.time * 6) % #CONGRATULATION_COLOURS + 1]
    self:centredText(view.congratulation, (Picture.DECK_X + Picture.CARD_W + Picture.W) / 2, 60, colour, self.font, 3)
end

-- The tube's rounded corners cut the picture.
function Screen:drawCorners()
    local radius = 9
    love.graphics.setColor(0, 0, 0)
    for row = 0, radius - 1 do
        local dy = radius - row - 0.5
        local inset = radius - math.floor(math.sqrt(radius * radius - dy * dy) + 0.5)
        for _, y in ipairs({ row, Picture.H - 1 - row }) do
            love.graphics.rectangle("fill", 0, y, inset, 1)
            love.graphics.rectangle("fill", Picture.W - inset, y, inset, 1)
        end
    end
end

return Screen

-- Draws the CRT picture: the top strip, deck, pay table, cards and bottom
-- strip. It only shows the values in `view`, which src/ui.lua fills in.

local Picture = require("src.picture")
local Machines = require("src.machines")
local Font = require("src.font")
local Settings = require("src.settings")
local Sprites = require("src.sprites")
local Themes = require("src.themes")

local Screen = {}
Screen.__index = Screen

-- The colours that both machines share. The rest are in src/themes.lua.
local C = {
    black = { 0.02, 0.02, 0.03 },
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

function Screen.new(machine, sprites, font, wideFont)
    return setmetatable({
        machine = machine, theme = Themes[machine.id].screen,
        sprites = sprites, font = font, wideFont = wideFont,
    }, Screen)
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
    love.graphics.setColor(self.theme.background)
    love.graphics.rectangle("fill", 0, 0, Picture.W, Picture.H)

    if view.payTableVisible then self:drawPayTable(view) end
    if view.extraJoker and view.time % 1 < 0.7 then
        self:centredText("LISÄJOKERI", Picture.PAY_X + Picture.PAY_W / 2, Picture.EXTRA_JOKER_Y, C.cyan, self.font)
    end
    self:drawCards(view.dealer)
    self:drawTopStrip(view)
    self:drawBottomStrip(view)
    if view.congratulation then self:drawCongratulation(view) end
    if view.settings then self:drawSettings(view.settings) end
    self:drawCorners()

    love.graphics.setScissor()
    love.graphics.pop()
end

function Screen:drawTopStrip(view)
    love.graphics.setColor(self.theme.strip)
    love.graphics.rectangle("fill", 0, 0, Picture.W, Picture.TOP_H)

    local unit = self.machine.unit
    local function moneyBox(x, w, label, value)
        box(x, 5, w, 15, C.blue, C.blueEdge)
        self:text(label, x + 4, 8, C.white, self.font)
        self:rightText(unit, x + w - 4, 8, C.white, self.font)
        local amount = Machines.amount(self.machine, value)
        local room = w - 16 - Font.textWidth(label, false) - Font.textWidth(unit, false)
        local font = Font.pick(amount, room) == "wide" and self.wideFont or self.font
        self:rightText(amount, x + w - 8 - Font.textWidth(unit, false), 8, C.white, font)
    end
    moneyBox(10, 94, "PELIT", view.pelit)
    moneyBox(210, 100, "VOITOT", view.voitot)

    local stake = Machines.amount(self.machine, self.machine.stakes[view.bet])
    if self.machine.decimals then   -- too long for the coin
        self:text("PANOS", 113, 8, C.blue)
        self:text(stake, 163, 8, C.blue)
        self:text(unit, 166 + Font.textWidth(stake, true), 8, C.blue, self.font)
        return
    end
    self:text("PANOS", 116, 8, C.blue)
    local cx, cy, radius = 180, 12, 11
    love.graphics.setColor(C.coinEdge)
    love.graphics.circle("fill", cx, cy, radius, 24)
    love.graphics.setColor(C.coin)
    love.graphics.circle("fill", cx, cy, radius - 1, 24)
    self:centredText(stake, cx + 1, cy - 9, C.black)
    love.graphics.setColor(C.black)
    love.graphics.draw(self.sprites.coinMk, cx - 5, cy + 2)
end

function Screen:drawPayTable(view)
    local x, right = Picture.PAY_X, Picture.PAY_X + Picture.PAY_W
    local unit = self.machine.unit
    local amountRight = right - Font.textWidth(unit, true) - 8
    for i, entry in ipairs(self.machine.paytable) do
        local y = Picture.PAY_Y + (i - 1) * Picture.PAY_ROW_H
        local colour = C.yellow
        if entry.id == view.highlight then
            love.graphics.setColor(C.green)
            love.graphics.rectangle("fill", x - 2, y, Picture.PAY_W + 4, Picture.PAY_ROW_H)
            colour = C.white
        end
        self:text(entry.name, x, y + 1, colour)
        self:rightText(unit, right, y + 1, colour)
        local pays = entry.pays[view.bet]
        self:rightText(pays and Machines.amount(self.machine, pays) or "-", amountRight, y + 1, colour)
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
    love.graphics.setColor(strip.amount and C.violet or self.theme.strip)
    love.graphics.rectangle("fill", 0, y, Picture.W, Picture.STRIP_H)

    if strip.amount then
        self:text(strip.left, 12, y + 7, C.darkViolet)
        local boxX = 14 + self.wideFont:getWidth(strip.left) + 4
        local amount = Machines.amount(self.machine, strip.amount)
        local boxW = math.max(40, Font.textWidth(amount, true) + 10)
        box(boxX, y + 3, boxW, 16, C.blue, C.blueEdge)
        self:centredText(amount, boxX + boxW / 2, y + 7, C.white)
        self:text(self.machine.unit, boxX + boxW + 5, y + 7, C.darkViolet)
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

function Screen:drawSettings(settings)
    box(4, 26, Picture.W - 8, 176, self.theme.panel, C.blueEdge)   -- wide enough to cover the deck
    self:centredText("ASETUKSET", Picture.W / 2, 32, C.white)
    for index, row in ipairs(Settings.ROWS) do
        local rect = Picture.settingsRow(index)
        box(rect.x, rect.y, rect.w, rect.h, C.blue, C.blueEdge)
        local textY = rect.y + 12
        self:text(tostring(index), rect.x + 8, textY, C.cyan, self.font)
        self:text(row.label, rect.x + 22, textY, C.white)
        self:rightText(settings:valueText(row.key), rect.x + rect.w - 8, textY, C.yellow)
    end
    self:centredText("VALITSE 1-4 VAIHTAA, MUU NAPPI SULKEE", Picture.W / 2, 189, C.blueEdge, self.font)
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

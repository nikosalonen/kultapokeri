-- Draws the machine around the CRT picture: red sides, grey front plate, name,
-- banner, printed pay table and rules, and the lit buttons.

local Layout = require("src.layout")

local Cabinet = {}
Cabinet.__index = Cabinet

local C = {
    red = { 0.72, 0.09, 0.07 },
    redLight = { 0.86, 0.16, 0.12 },
    redDark = { 0.46, 0.04, 0.04 },
    plate = { 0.47, 0.45, 0.42 },
    plateLight = { 0.60, 0.58, 0.55 },
    line = { 0.36, 0.09, 0.09 },
    ink = { 0.08, 0.07, 0.07 },
    navy = { 0.09, 0.11, 0.17 },
    gold = { 0.98, 0.72, 0.18 },
    dullGold = { 0.52, 0.42, 0.26 },
    panel = { 0.17, 0.17, 0.18 },
    panelLight = { 0.32, 0.32, 0.34 },
    panelDark = { 0.07, 0.07, 0.08 },
    black = { 0.03, 0.03, 0.03 },
    orange = { 0.96, 0.58, 0.14 },
    orangeLight = { 1.00, 0.72, 0.28 },
    bannerEdge = { 0.14, 0.28, 0.62 },
    bannerGreen = { 0.05, 0.36, 0.16 },
    hint = { 0.62, 0.62, 0.66 },
}

local CAP = {
    red = { 1.00, 0.27, 0.16 },
    blue = { 0.20, 0.62, 0.95 },
    yellow = { 1.00, 0.82, 0.20 },
    green = { 0.32, 0.90, 0.32 },
    grey = { 0.52, 0.52, 0.56 },
}
local UNLIT = 0.45

-- needsKeys marks lines that only help players with a keyboard.
local RULES = {
    { "PELIOHJE" }, { "" },
    { "PUDOTA RAHAA" }, { "K 5 MK, J 1 MK", needsKeys = true }, { "" },
    { "VALITSE PANOS." }, { "JOKERI TULEE" }, { "PELIIN 3 MK:STA" }, { "" },
    { "VALITSE HYVÄT" }, { "KORTIT JA PAINA" }, { "JAKO." }, { "" },
    { "TUPLAUKSESSA" }, { "ÄSSÄ ON 1 JA" }, { "SEISKA HÄVIÄÄ." }, { "" },
    { "M ÄÄNET", needsKeys = true }, { "F KOKO RUUTU", needsKeys = true }, { "S JUOVAT", needsKeys = true },
    { "A ASETUKSET", needsKeys = true },
}

function Cabinet.new(machine, sprites, font)
    return setmetatable({ machine = machine, sprites = sprites, font = font }, Cabinet)
end

local function fill(colour, x, y, w, h, alpha)
    love.graphics.setColor(colour[1], colour[2], colour[3], alpha or 1)
    love.graphics.rectangle("fill", x, y, w, h)
end

local function outline(colour, x, y, w, h)
    fill(colour, x, y, w, 1)
    fill(colour, x, y + h - 1, w, 1)
    fill(colour, x, y, 1, h)
    fill(colour, x + w - 1, y, 1, h)
end

function Cabinet:text(text, x, y, colour, scaleX, scaleY)
    love.graphics.setFont(self.font)
    love.graphics.setColor(colour)
    love.graphics.print(text, math.floor(x), math.floor(y), 0, scaleX or 1, scaleY or scaleX or 1)
end

function Cabinet:centredText(text, cx, y, colour, scaleX, scaleY)
    self:text(text, cx - self.font:getWidth(text) * (scaleX or 1) / 2, y, colour, scaleX, scaleY)
end

-- buttons: list of { id, lines, colour, lit, pressed, hint, x, y, w, h }.
-- showKeys: the player uses a keyboard, so key names help.
function Cabinet:draw(L, buttons, showKeys)
    if not L.bare then
        self:drawBody(L)
        self:drawHeader(L.header)
        self:drawBanner(L.banner)
    end
    if L.payPanel then self:drawPayPanel(L.payPanel) end
    if L.emblem then self:drawEmblem(L.emblem) end
    if L.rulesPanel then self:drawRules(L.rulesPanel, showKeys) end
    if L.lower then self:drawLower(L.lower) end

    local glass = L.glass
    fill(C.ink, glass.x - 1, glass.y - 1, glass.w + 2, glass.h + 2)
    fill({ 0, 0, 0 }, glass.x, glass.y, glass.w, glass.h)

    for _, button in ipairs(buttons) do
        self:drawButton(button)
        if L.hintY and showKeys and button.hint then
            self:centredText(button.hint, button.x + button.w / 2, L.hintY, C.hint)
        end
    end
end

function Cabinet:drawBody(L)
    fill(C.red, 0, 0, L.w, L.h)
    fill(C.redLight, 0, 0, 1, L.h)
    fill(C.redDark, L.w - 2, 0, 2, L.h)
    -- Front plate, down to the button panel.
    fill(C.plate, 3, 0, L.w - 6, L.panelY)
    fill(C.plateLight, 3, 0, L.w - 6, 1)
    if L.kind == "landscape" then
        for inset = 0, 4, 2 do
            outline(C.line, 5 + inset / 2, 41 + inset / 2, L.w - 10 - inset, L.panelY - 43 - inset)
        end
    end

    local bottom = L.lower and L.lower.y or L.h
    fill(C.panel, 3, L.panelY, L.w - 6, bottom - L.panelY)
    fill(C.panelLight, 3, L.panelY, L.w - 6, 1)
    fill(C.panelDark, 3, bottom - 2, L.w - 6, 2)
end

function Cabinet:drawTitle(cx, y, colour)
    local title, suit = self.sprites.title, self.sprites.suits.s
    local width = title:getWidth() + 26
    local left = math.floor(cx - width / 2)
    love.graphics.setColor(colour)
    love.graphics.draw(title, left + 13, y)
    love.graphics.draw(suit, left, y + 2)
    love.graphics.draw(suit, left + width - 9, y + 2)
end

function Cabinet:drawHeader(rect)
    fill(C.navy, rect.x, rect.y, rect.w, rect.h)
    outline(C.ink, rect.x, rect.y, rect.w, rect.h)
    self:drawTitle(rect.x + rect.w / 2, rect.y + math.floor((rect.h - 14) / 2), C.gold)
end

function Cabinet:drawBanner(rect)
    fill(C.bannerEdge, rect.x, rect.y, rect.w, rect.h)
    fill(C.orange, rect.x + 2, rect.y + 2, rect.w - 4, rect.h - 4)
    -- The lamp behind the banner makes its middle brighter.
    fill(C.orangeLight, rect.x + 24, rect.y + 5, rect.w - 48, rect.h - 10, 0.6)

    -- A fan of cards at each end, cut by the banner's edge.
    love.graphics.setScissor(rect.x + 2, rect.y + 2, rect.w - 4, rect.h - 4)
    love.graphics.setColor(1, 1, 1)
    local cards = self.sprites.cards
    for i, image in ipairs({ self.sprites.back, self.sprites.back, self.sprites.back }) do
        love.graphics.draw(image, rect.x + 8 + i * 5, rect.y + 8, -0.45 + i * 0.15, 0.5, 0.5)
    end
    for i, image in ipairs({ cards["14s"], cards["14h"], cards.JO }) do
        love.graphics.draw(image, rect.x + rect.w - 48 + i * 6, rect.y + 4 + i, -0.1 + i * 0.15, 0.5, 0.5)
    end
    love.graphics.setScissor()

    local cx, y = rect.x + rect.w / 2, rect.y + math.floor((rect.h - 26) / 2)
    self:centredText("PÄÄVOITTO", cx, y, C.ink)
    self:centredText("100", cx, y + 9, C.bannerGreen, 3, 2)
    self:text("MK", cx - 41, y + 16, C.bannerGreen)
    self:text("MK", cx + 31, y + 16, C.bannerGreen)
end

function Cabinet:printedBox(rect)
    outline(C.line, rect.x, rect.y, rect.w, rect.h)
end

function Cabinet:drawPayPanel(rect)
    self:printedBox(rect)
    self:centredText("VOITOT MK", rect.x + rect.w / 2, rect.y + 5, C.ink)
    for i, entry in ipairs(self.machine.paytable) do
        local y = rect.y + 8 + i * 11
        local lowest = entry.pays[1] or entry.pays[2] or entry.pays[3]
        local range = lowest .. "-" .. entry.pays[#entry.pays]
        self:text(entry.name, rect.x + 3, y, C.ink)
        self:text(range, rect.x + rect.w - 3 - self.font:getWidth(range), y, C.ink)
    end
end

function Cabinet:drawEmblem(rect)
    self:printedBox(rect)
    local cx = rect.x + rect.w / 2
    self:centredText("PELKKÄÄ HUVIA:", cx, rect.y + 10, C.ink)
    self:centredText("EI OIKEAA", cx, rect.y + 24, C.ink)
    self:centredText("RAHAA", cx, rect.y + 35, C.ink)
    love.graphics.setColor(C.ink)
    love.graphics.draw(self.sprites.suits.s, math.floor(cx - 18), rect.y + 58, 0, 4, 4)
end

function Cabinet:drawRules(rect, showKeys)
    self:printedBox(rect)
    local y = rect.y + 6
    for _, line in ipairs(RULES) do
        if showKeys or not line.needsKeys then
            self:text(line[1], rect.x + 4, y, C.ink)
            y = y + (line[1] == "" and 6 or 11)
        end
    end
end

-- The part of the cabinet below the buttons on a tall phone screen.
function Cabinet:drawLower(rect)
    fill(C.red, rect.x, rect.y, rect.w, rect.h)
    fill(C.redLight, rect.x, rect.y, 1, rect.h)
    fill(C.redDark, rect.x, rect.y, rect.w, 2)
    fill(C.redDark, rect.x + rect.w - 2, rect.y, 2, rect.h)
    local plateH = 44
    if rect.h < plateH + 16 then return end

    local y = rect.y + 14
    fill(C.black, rect.x + 14, y, rect.w - 28, plateH)
    outline(C.dullGold, rect.x + 14, y, rect.w - 28, plateH)
    self:drawTitle(rect.x + rect.w / 2, y + 15, C.dullGold)

    y = y + plateH + 10
    if y + plateH + 10 > rect.y + rect.h then return end
    -- Coin tray.
    fill(C.black, rect.x + 14, y, rect.w - 28, plateH)
    fill(C.panel, rect.x + rect.w - 122, y + 9, 88, 26)
    fill(C.ink, rect.x + rect.w - 120, y + 11, 84, 22)
    fill(C.panelLight, rect.x + rect.w - 122, y + 34, 88, 2)
end

function Cabinet:drawButton(button)
    local x, y, w, h = button.x, button.y, button.w, button.h
    local offset = button.pressed and 1 or 0
    local cap = CAP[button.colour]
    local hasLamp = button.colour ~= "grey"
    local shade = (button.lit or not hasLamp) and 1 or UNLIT

    if button.lit then   -- the lamp shines on the panel around the button
        fill(cap, x - 3, y - 3, w + 6, h + 6, 0.13)
        fill(cap, x - 2, y - 2, w + 4, h + 4, 0.18)
    end
    fill(C.black, x - 1, y - 1, w + 2, h + 2)
    fill({ cap[1] * shade, cap[2] * shade, cap[3] * shade }, x, y + offset, w, h - 1 - offset)
    fill({ 1, 1, 1 }, x, y + offset, w, 1, button.lit and 0.55 or 0.15)
    fill({ 1, 1, 1 }, x, y + offset, 1, h - 1 - offset, button.lit and 0.35 or 0.10)
    fill({ 0, 0, 0 }, x, y + h - 3, w, 2, 0.35)
    if button.lit then
        fill({ 1, 1, 1 }, x + 5, y + 4 + offset, w - 10, h - 11, 0.22)
    end

    -- Tall buttons get taller letters.
    local stretch = h >= 40 and 2 or 1
    local lineH = 8 * stretch + 2
    local colour = (button.lit or not hasLamp) and C.ink or { 0.02, 0.02, 0.02, 0.85 }
    -- Capitals leave the top row of their glyphs empty, so lift the text a little.
    local textY = y + offset + math.floor((h - #button.lines * lineH) / 2) - stretch
    for i, line in ipairs(button.lines) do
        self:centredText(line, x + w / 2 + 0.5, textY + (i - 1) * lineH, colour, 1, stretch)
    end
end

return Cabinet

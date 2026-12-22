-- Draws the machine around the CRT picture: sides, front plate, name, banner,
-- printed pay table and rules, and the lit buttons. Colours and rules come from
-- src/themes.lua.

local Machines = require("src.machines")
local Themes = require("src.themes")

local Cabinet = {}
Cabinet.__index = Cabinet

local CAP = {
    red = { 1.00, 0.27, 0.16 },
    blue = { 0.20, 0.62, 0.95 },
    yellow = { 1.00, 0.82, 0.20 },
    green = { 0.32, 0.90, 0.32 },
    grey = { 0.52, 0.52, 0.56 },
}
local UNLIT = 0.45

function Cabinet.new(machine, sprites, font)
    local theme = Themes[machine.id]
    return setmetatable({
        machine = machine, theme = theme, colours = theme.cabinet, sprites = sprites, font = font,
    }, Cabinet)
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
    local C = self.colours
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
    local C = self.colours
    fill(C.body, 0, 0, L.w, L.h)
    fill(C.bodyLight, 0, 0, 1, L.h)
    fill(C.bodyDark, L.w - 2, 0, 2, L.h)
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
    local C = self.colours
    fill(C.header, rect.x, rect.y, rect.w, rect.h)
    outline(C.ink, rect.x, rect.y, rect.w, rect.h)
    self:drawTitle(rect.x + rect.w / 2, rect.y + math.floor((rect.h - 14) / 2), C.title)
end

function Cabinet:drawBanner(rect)
    local C = self.colours
    fill(C.bannerEdge, rect.x, rect.y, rect.w, rect.h)
    fill(C.banner, rect.x + 2, rect.y + 2, rect.w - 4, rect.h - 4)
    -- The lamp behind the banner makes its middle brighter.
    fill(C.bannerLight, rect.x + 24, rect.y + 5, rect.w - 48, rect.h - 10, 0.6)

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
    if not self.theme.unitOnBothSides then
        self:centredText(Machines.roundSum(self.machine, self.machine.mainPrize), cx, y + 9, C.prize, 3, 2)
        return
    end
    self:centredText(tostring(self.machine.mainPrize), cx, y + 9, C.prize, 3, 2)
    self:text(self.machine.unit, cx - 41, y + 16, C.prize)
    self:text(self.machine.unit, cx + 31, y + 16, C.prize)
end

function Cabinet:printedBox(rect)
    local C = self.colours
    outline(C.line, rect.x, rect.y, rect.w, rect.h)
end

function Cabinet:drawPayPanel(rect)
    local C = self.colours
    self:printedBox(rect)
    local multiples = self.machine.multiples
    self:centredText(multiples and "VOITOT X PANOS" or "VOITOT MK", rect.x + rect.w / 2, rect.y + 5, C.print)
    for i, entry in ipairs(self.machine.paytable) do
        local y = rect.y + 8 + i * 11
        local lowest = entry.pays[1] or entry.pays[2] or entry.pays[3]
        local pays = multiples and multiples[entry.id] or (lowest .. "-" .. entry.pays[#entry.pays])
        self:text(entry.name, rect.x + 3, y, C.print)
        self:text(pays, rect.x + rect.w - 3 - self.font:getWidth(pays), y, C.print)
    end
end

function Cabinet:drawEmblem(rect)
    local C = self.colours
    self:printedBox(rect)
    local cx = rect.x + rect.w / 2
    self:centredText("PELKKÄÄ HUVIA:", cx, rect.y + 10, C.print)
    self:centredText("EI OIKEAA", cx, rect.y + 24, C.print)
    self:centredText("RAHAA", cx, rect.y + 35, C.print)
    love.graphics.setColor(C.print)
    love.graphics.draw(self.sprites.suits.s, math.floor(cx - 18), rect.y + 58, 0, 4, 4)
end

function Cabinet:drawRules(rect, showKeys)
    local C = self.colours
    self:printedBox(rect)
    local y = rect.y + Themes.RULES_TOP
    for _, line in ipairs(self.theme.rules) do
        if showKeys or not line.needsKeys then
            self:text(line[1], rect.x + 4, y, C.print)
            y = y + Themes.ruleHeight(line)
        end
    end
end

-- The part of the cabinet below the buttons on a tall phone screen.
function Cabinet:drawLower(rect)
    local C = self.colours
    fill(C.body, rect.x, rect.y, rect.w, rect.h)
    fill(C.bodyLight, rect.x, rect.y, 1, rect.h)
    fill(C.bodyDark, rect.x, rect.y, rect.w, 2)
    fill(C.bodyDark, rect.x + rect.w - 2, rect.y, 2, rect.h)
    local plateH = 44
    if rect.h < plateH + 16 then return end

    local y = rect.y + 14
    fill(C.black, rect.x + 14, y, rect.w - 28, plateH)
    outline(C.dullTitle, rect.x + 14, y, rect.w - 28, plateH)
    self:drawTitle(rect.x + rect.w / 2, y + 15, C.dullTitle)

    y = y + plateH + 10
    if y + plateH + 10 > rect.y + rect.h then return end
    -- Coin tray.
    fill(C.black, rect.x + 14, y, rect.w - 28, plateH)
    fill(C.panel, rect.x + rect.w - 122, y + 9, 88, 26)
    fill(C.ink, rect.x + rect.w - 120, y + 11, 84, 22)
    fill(C.panelLight, rect.x + rect.w - 122, y + 34, 88, 2)
end

function Cabinet:drawButton(button)
    local C = self.colours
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

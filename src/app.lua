-- Wires the game to LÖVE: scaling the virtual screen to the window, the CRT
-- look (scanlines and vignette), window keys, and saving the money between runs.

local Game = require("src.game")
local UI = require("src.ui")
local Sound = require("src.sound")
local Sprites = require("src.sprites")
local font = require("src.font")

local SAVE_FILE = "credits.txt"

local App = { scanlines = true }

local function loadCredits()
    local saved = love.filesystem.getInfo(SAVE_FILE) and love.filesystem.read(SAVE_FILE)
    return tonumber(saved) or Game.START_CREDITS
end

local function makeVignette()
    local w, h = 80, 60
    local pixels = love.image.newImageData(w, h)
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local dx = (x + 0.5) / w - 0.5
            local dy = (y + 0.5) / h - 0.5
            local distance = math.sqrt(dx * dx + dy * dy) / 0.707
            local alpha = math.max(0, (distance - 0.55) / 0.45) ^ 1.6 * 0.55
            pixels:setPixel(x, y, 0, 0, 0, alpha)
        end
    end
    local image = love.graphics.newImage(pixels)
    image:setFilter("linear", "linear")
    return image
end

function App.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    App.font = font.build(1)
    App.sprites = Sprites.build(App.font)
    App.sound = Sound.new()
    App.game = Game.new({ randomInt = love.math.random, credits = loadCredits() })
    App.lastSaved = App.game.credits
    App.ui = UI.new(App.game, App.sprites, App.sound, App.font)
    App.canvas = love.graphics.newCanvas(UI.W, UI.H)
    App.vignette = makeVignette()
    App.layout()
end

-- Integer scaling keeps pixels even; use it unless it wastes a lot of space.
function App.layout()
    local width, height = love.graphics.getDimensions()
    local scale = math.min(width / UI.W, height / UI.H)
    if scale >= 1 and scale - math.floor(scale) < 0.2 then
        scale = math.floor(scale)
    end
    App.scale = scale
    App.offsetX = math.floor((width - UI.W * scale) / 2)
    App.offsetY = math.floor((height - UI.H * scale) / 2)
end

-- A pending win counts as yours, so it is not lost if the game closes.
local function savedTotal()
    return App.game.credits + App.game.win
end

-- Saves whenever the money changes. A browser tab can close without calling
-- love.quit, so saving only on quit would lose the money on the web build.
local function saveIfChanged()
    local total = savedTotal()
    if total ~= App.lastSaved then
        love.filesystem.write(SAVE_FILE, tostring(total))
        App.lastSaved = total
    end
end

function App.update(dt)
    App.ui:update(dt)
    saveIfChanged()
end

function App.draw()
    love.graphics.setCanvas(App.canvas)
    love.graphics.clear(0, 0, 0, 1)
    App.ui:render()
    love.graphics.setCanvas()

    love.graphics.clear(0.02, 0.02, 0.02)
    local scale, ox, oy = App.scale, App.offsetX, App.offsetY
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(App.canvas, ox, oy, 0, scale, scale)

    if App.scanlines and scale >= 2 then
        love.graphics.setColor(0, 0, 0, 0.28)
        local lineHeight = math.max(1, math.floor(scale / 2))
        for row = 1, UI.SCREEN_H do
            local y = math.floor(oy + row * scale + 0.5) - lineHeight
            love.graphics.rectangle("fill", ox, y, UI.W * scale, lineHeight)
        end
    end
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(App.vignette, ox, oy, 0,
        UI.W * scale / App.vignette:getWidth(), UI.SCREEN_H * scale / App.vignette:getHeight())
end

function App.keypressed(key)
    if key == "escape" then
        -- In a browser, quitting would just freeze the page.
        if love.system.getOS() ~= "Web" then love.event.quit() end
    elseif key == "f" or key == "f11" then
        love.window.setFullscreen(not love.window.getFullscreen(), "desktop")
        App.layout()
    elseif key == "m" then
        App.sound:toggleMute()
    elseif key == "s" then
        App.scanlines = not App.scanlines
    else
        App.ui:keypressed(key)
    end
end

function App.mousepressed(x, y, button)
    if button ~= 1 then return end
    App.ui:clicked((x - App.offsetX) / App.scale, (y - App.offsetY) / App.scale)
end

function App.resize()
    App.layout()
end

function App.quit()
    saveIfChanged()
end

return App

-- Wires the game to LÖVE: scaling the virtual screen to the window, the CRT
-- look (scanlines and vignette), window keys, and saving between runs.

local Bank = require("src.bank")
local Settings = require("src.settings")
local UI = require("src.ui")
local Layout = require("src.layout")
local Sound = require("src.sound")
local Sprites = require("src.sprites")
local font = require("src.font")

local App = {}

local function readFile(name)
    return love.filesystem.getInfo(name) and love.filesystem.read(name) or nil
end

local function makeVignette()
    local w, h = 80, 60
    local pixels = love.image.newImageData(w, h)
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local dx = (x + 0.5) / w - 0.5
            local dy = (y + 0.5) / h - 0.5
            local distance = math.sqrt(dx * dx + dy * dy) / 0.707
            local alpha = math.max(0, (distance - 0.55) / 0.45) ^ 1.6 * 0.40
            pixels:setPixel(x, y, 0, 0, 0, alpha)
        end
    end
    local image = love.graphics.newImage(pixels)
    image:setFilter("linear", "linear")
    return image
end

function App.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    local normalFont, wideFont = font.build(), font.build({ wide = true })
    App.sound = Sound.new()
    App.bank = Bank.new({ read = readFile, write = love.filesystem.write }, love.math.random)
    App.settings = Settings.new(readFile(Settings.FILE))
    App.settings.onChange = App.settingChanged
    App.sound:setMuted(not App.settings.sound)
    App.fonts = { normal = normalFont, wide = wideFont }
    App.sprites = Sprites.build(normalFont, wideFont)
    App.vignette = makeVignette()
    App.uis, App.ui = {}, nil
    App.useMachine(App.settings.machine)
end

-- Saves whenever the money changes. A browser tab can close without calling
-- love.quit, so saving only on quit would lose the money on the web build.
-- There, web/index.html moves the files on to the browser's storage.
local function saveMoney()
    App.bank:saveIfChanged(App.ui.game.machine.id)
end

-- Goes to one of the machines. Each has its own table, so a hand that is left
-- behind waits there.
function App.useMachine(id)
    local usingTouch = App.ui and App.ui.usingTouch or false
    if App.ui then saveMoney() end
    if not App.uis[id] then
        App.uis[id] = UI.new(App.bank:game(id), App.sprites[id], App.sound, App.fonts.normal, App.fonts.wide,
            App.fitLayout(), App.settings)
    end
    App.ui = App.uis[id]
    App.ui.usingTouch = usingTouch
    App.layout()
end

function App.fitLayout()
    local width, height = love.graphics.getDimensions()
    return Layout.fit(width, height, not App.settings.cabinet)
end

function App.settingChanged(key)
    love.filesystem.write(Settings.FILE, App.settings:encode())
    if key == "machine" then
        App.useMachine(App.settings.machine)
    elseif key == "cabinet" then
        App.layout()
    elseif key == "sound" then
        App.sound:setMuted(not App.settings.sound)
    end
end

-- Picks the landscape or portrait machine for the window, then scales it.
-- Integer scaling keeps pixels even; use it unless it wastes a lot of space.
function App.layout()
    local width, height = love.graphics.getDimensions()
    local L = App.fitLayout()
    if not App.canvas or App.canvas:getWidth() ~= L.w or App.canvas:getHeight() ~= L.h then
        App.canvas = love.graphics.newCanvas(L.w, L.h)
    end
    App.L = L
    App.ui:setLayout(L)

    -- On high-DPI screens every virtual pixel covers several real pixels, so
    -- uneven fractional scaling is invisible; snap only on 1x screens.
    local scale = math.min(width / L.w, height / L.h)
    local highDPI = love.window.getDPIScale() >= 2
    if not highDPI and scale >= 1 and scale - math.floor(scale) < 0.2 then
        scale = math.floor(scale)
    end
    App.scale = scale
    App.offsetX = math.floor((width - L.w * scale) / 2)
    App.offsetY = math.floor((height - L.h * scale) / 2)
end

function App.update(dt)
    App.ui:update(dt)
    App.sound:update()
    saveMoney()
end

function App.draw()
    love.graphics.setCanvas(App.canvas)
    love.graphics.clear(0, 0, 0, 1)
    App.ui:render()
    love.graphics.setCanvas()

    love.graphics.clear(0.02, 0.02, 0.02)
    local scale, ox, oy, L = App.scale, App.offsetX, App.offsetY, App.L
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(App.canvas, ox, oy, 0, scale, scale)

    -- The CRT look covers the picture only, not the cabinet.
    local glass = L.glass
    local x, y, width = ox + glass.x * scale, oy + glass.y * scale, glass.w * scale
    if App.settings.scanlines and scale >= 2 then
        love.graphics.setColor(0, 0, 0, 0.22)
        local lineHeight = math.max(1, math.floor(scale / 2))
        for row = 1, glass.h do
            love.graphics.rectangle("fill", x, math.floor(y + row * scale + 0.5) - lineHeight, width, lineHeight)
        end
    end
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(App.vignette, x, y, 0,
        width / App.vignette:getWidth(), glass.h * scale / App.vignette:getHeight())
end

function App.keypressed(key)
    if key == "escape" and App.settings.isOpen then
        App.ui:press("settings")
    elseif key == "escape" then
        -- In a browser, quitting would just freeze the page.
        if love.system.getOS() ~= "Web" then love.event.quit() end
    elseif key == "f" or key == "f11" then
        love.window.setFullscreen(not love.window.getFullscreen(), "desktop")
        App.layout()
    elseif key == "m" then
        App.settings:toggle("sound")
    elseif key == "h" then
        App.ui:toggleCabinet()
    elseif key == "s" then
        App.settings:toggle("scanlines")
    else
        App.ui:keypressed(key)
    end
end

local function pressAt(x, y)
    App.ui:clicked((x - App.offsetX) / App.scale, (y - App.offsetY) / App.scale)
end

-- Touch screens also send a copy of each tap as a mouse click; skip those,
-- because touchpressed already handled the tap.
function App.mousepressed(x, y, button, istouch)
    if button ~= 1 or istouch then return end
    pressAt(x, y)
end

function App.touchpressed(id, x, y)
    App.ui.usingTouch = true
    pressAt(x, y)
end

function App.resize()
    App.layout()
end

function App.quit()
    saveMoney()
end

return App

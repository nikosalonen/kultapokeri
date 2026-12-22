function love.conf(t)
    t.identity = "kultapokeri"   -- save folder name
    t.version = "11.5"           -- LÖVE version this game targets

    t.window.title = "Kultapokeri"
    t.window.width = 1120
    t.window.height = 720
    -- Small enough for any phone in either direction. In a browser the
    -- window follows the page, and a larger minimum would squeeze the picture.
    t.window.minwidth = 240
    t.window.minheight = 240
    t.window.resizable = true
    t.window.highdpi = true
    t.window.vsync = 1

    t.modules.joystick = false
    t.modules.physics = false
    t.console = false
end

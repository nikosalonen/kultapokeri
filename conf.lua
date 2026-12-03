function love.conf(t)
    t.identity = "kultapokeri"   -- save folder name
    t.version = "11.5"           -- LÖVE version this game targets

    t.window.title = "Kultapokeri"
    t.window.width = 800
    t.window.height = 700
    t.window.minwidth = 400
    t.window.minheight = 350
    t.window.resizable = true
    t.window.highdpi = true
    t.window.vsync = 1

    t.modules.joystick = false
    t.modules.physics = false
    t.console = false
end

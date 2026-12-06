local App = require("src.app")

love.load = App.load
love.update = App.update
love.draw = App.draw
love.keypressed = App.keypressed
love.mousepressed = App.mousepressed
love.touchpressed = App.touchpressed
love.resize = App.resize
love.quit = App.quit

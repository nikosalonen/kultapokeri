package.path = "./?.lua;" .. package.path
local T = require("tests.lib")
require("tests.poker_test")
require("tests.game_test")
require("tests.sprite_data_test")
require("tests.layout_test")
require("tests.music_test")
T.run()

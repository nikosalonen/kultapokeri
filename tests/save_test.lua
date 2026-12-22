local T = require("tests.lib")
local Save = require("src.save")
local test, eq = T.test, T.eq

local function decodes(name, text, oldText, pelit, voitot, extraJoker)
    test("save: " .. name, function()
        local gotPelit, gotVoitot, gotExtraJoker = Save.decode(text, oldText)
        eq(gotPelit, pelit, "pelit"); eq(gotVoitot, voitot, "voitot")
        eq(gotExtraJoker or false, extraJoker or false, "extra joker")
    end)
end

decodes("reads back what was written", Save.encode(12, 345), nil, 12, 345)
decodes("reads back the extra joker", Save.encode(12, 345, true), nil, 12, 345, true)
decodes("a file from before the extra joker", "12 345", nil, 12, 345)
decodes("rubbish after the money is a damaged file", "10 20 rubbish", nil, nil, nil)
decodes("no money at all is a valid save", "0 0", nil, 0, 0)
decodes("no files", nil, nil, nil, nil)
decodes("old penny save is rounded up to whole marks", nil, "1980", 20, 0)
decodes("the new file wins over the old one", "3 4", "9900", 3, 4)
decodes("a damaged new file falls back to the old one", "3", "500", 5, 0)
decodes("damaged files are ignored", "-5 abc", "nan", nil, nil)

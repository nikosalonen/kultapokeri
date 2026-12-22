-- Where things sit in the CRT picture, in picture pixels. The picture is the
-- same on every device; src/layout.lua decides where it goes on the cabinet.
-- Measured from a photo of the original machine's screen.

local Picture = {
    W = 320, H = 228,
    TOP_H = 24,                    -- grey strip with PELIT, PANOS and VOITOT
    STRIP_Y = 205, STRIP_H = 23,   -- bottom strip with VALITTU and VOITIT
    CARD_W = 51, CARD_H = 86,
    CARD_Y = 115,
    DECK_X = 5, DECK_Y = 26,
    PAY_X = 118, PAY_Y = 27, PAY_W = 172, PAY_ROW_H = 10,
    EXTRA_JOKER_Y = 107,           -- LISÄJOKERI, between the pay table and the cards
}

function Picture.cardX(slot)
    return 20 + (slot - 1) * 57
end

-- The rows of the settings panel, tall enough to tap on a phone.
function Picture.settingsRow(index)
    return { x = 16, y = 44 + (index - 1) * 36, w = 288, h = 32 }
end

return Picture

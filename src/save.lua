-- Reads and writes the saved money as text. Pure Lua, so it can be tested.

local Save = {}

-- Version 1 of the game kept one number, in pennies, in this file.
Save.OLD_FILE = "credits.txt"
Save.FILE = "money.txt"
Save.SETTINGS_FILE = "settings.txt"

function Save.encode(pelit, voitot)
    return string.format("%d %d", pelit, voitot)
end

-- Returns pelit and voitot, or nothing when there is no usable save.
-- Either argument may be nil or damaged.
function Save.decode(text, oldText)
    local pelit, voitot = (text or ""):match("^(%d+) (%d+)%s*$")
    if pelit then return tonumber(pelit), tonumber(voitot) end
    local pennies = (oldText or ""):match("^(%d+)%s*$")
    if pennies then return math.ceil(tonumber(pennies) / 100), 0 end
end

function Save.encodeSettings(settings)
    return "cabinet " .. (settings.cabinet and "on" or "off")
end

-- The cabinet is shown unless the player has hidden it.
function Save.decodeSettings(text)
    return { cabinet = not (text or ""):match("^cabinet off%s*$") }
end

return Save

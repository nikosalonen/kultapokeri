-- Reads and writes the saved money as text. Pure Lua, so it can be tested.

local Save = {}

local EXTRA_JOKER = " joker"

-- extraJoker: the next round has an extra joker in its deck.
function Save.encode(pelit, voitot, extraJoker)
    return string.format("%d %d", pelit, voitot) .. (extraJoker and EXTRA_JOKER or "")
end

-- Returns pelit, voitot and extraJoker, or nothing when there is no usable
-- save. Either argument may be nil or damaged. oldText is from version 1 of
-- the game, which kept one number, in pennies.
function Save.decode(text, oldText)
    local pelit, voitot, rest = (text or ""):match("^(%d+) (%d+)(.-)%s*$")
    if pelit and (rest == "" or rest == EXTRA_JOKER) then
        return tonumber(pelit), tonumber(voitot), rest == EXTRA_JOKER
    end
    local pennies = (oldText or ""):match("^(%d+)%s*$")
    if pennies then return math.ceil(tonumber(pennies) / 100), 0, false end
end

return Save

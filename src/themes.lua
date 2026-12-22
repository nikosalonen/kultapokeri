-- How each machine looks: colours and printed rules. Pure Lua. The shapes are
-- the same on both machines and live in src/cabinet.lua and src/screen.lua.

local Themes = {}

Themes.kulta = {
    cabinet = {
        body = { 0.72, 0.09, 0.07 },
        bodyLight = { 0.86, 0.16, 0.12 },
        bodyDark = { 0.46, 0.04, 0.04 },
        plate = { 0.47, 0.45, 0.42 },       -- the front around the screen
        plateLight = { 0.60, 0.58, 0.55 },
        line = { 0.36, 0.09, 0.09 },        -- frames printed on the plate
        print = { 0.08, 0.07, 0.07 },       -- text printed on the plate
        ink = { 0.08, 0.07, 0.07 },         -- text on buttons and the banner, dark edges
        header = { 0.09, 0.11, 0.17 },
        title = { 0.98, 0.72, 0.18 },
        dullTitle = { 0.52, 0.42, 0.26 },
        panel = { 0.17, 0.17, 0.18 },       -- behind the buttons
        panelLight = { 0.32, 0.32, 0.34 },
        panelDark = { 0.07, 0.07, 0.08 },
        black = { 0.03, 0.03, 0.03 },
        banner = { 0.96, 0.58, 0.14 },
        bannerLight = { 1.00, 0.72, 0.28 },
        bannerEdge = { 0.14, 0.28, 0.62 },
        prize = { 0.05, 0.36, 0.16 },
        hint = { 0.62, 0.62, 0.66 },
    },
    screen = {
        background = { 0.02, 0.02, 0.03 },
        strip = { 0.68, 0.72, 0.74 },
        panel = { 0.04, 0.08, 0.28 },       -- behind the settings
    },
    cards = {
        back = { 0.70, 0.06, 0.16 },
        backLines = { 0.96, 0.80, 0.84 },
        jokerLetters = { { 0.84, 0.05, 0.12 }, { 0.10, 0.58, 0.20 } },   -- taking turns
        joker = "joker",                    -- the drawing in src/sprite_data.lua
    },
    unitOnBothSides = true,                 -- the banner says "MK 100 MK"
    -- needsKeys marks lines that only help players with a keyboard.
    rules = {
        { "PELIOHJE" }, { "" },
        { "PUDOTA RAHAA" }, { "K 5 MK, J 1 MK", needsKeys = true }, { "" },
        { "VALITSE PANOS." }, { "JOKERI TULEE" }, { "PELIIN 3 MK:STA" }, { "" },
        { "VALITSE HYVÄT" }, { "KORTIT JA PAINA" }, { "JAKO." }, { "" },
        { "TUPLAUKSESSA" }, { "ÄSSÄ ON 1 JA" }, { "SEISKA HÄVIÄÄ." }, { "" },
    },
}

-- The euro machine's charcoal and blue glass. No picture of its screen was
-- found, so the screen, the card backs and the joker are our own.
Themes.jokeri = {
    cabinet = {
        body = { 0.13, 0.14, 0.16 },
        bodyLight = { 0.26, 0.27, 0.30 },
        bodyDark = { 0.05, 0.05, 0.06 },
        plate = { 0.10, 0.42, 0.72 },
        plateLight = { 0.36, 0.66, 0.90 },
        line = { 0.55, 0.85, 0.97 },
        print = { 0.96, 0.97, 1.00 },
        ink = { 0.08, 0.07, 0.07 },
        header = { 0.05, 0.14, 0.36 },
        title = { 0.98, 0.80, 0.22 },
        dullTitle = { 0.30, 0.46, 0.64 },
        panel = { 0.17, 0.17, 0.18 },
        panelLight = { 0.32, 0.32, 0.34 },
        panelDark = { 0.07, 0.07, 0.08 },
        black = { 0.03, 0.03, 0.03 },
        banner = { 0.98, 0.80, 0.22 },
        bannerLight = { 1.00, 0.92, 0.52 },
        bannerEdge = { 0.05, 0.14, 0.36 },
        prize = { 0.08, 0.20, 0.62 },
        hint = { 0.62, 0.62, 0.66 },
    },
    screen = {
        background = { 0.04, 0.07, 0.26 },
        strip = { 0.56, 0.74, 0.92 },
        panel = { 0.02, 0.04, 0.16 },
    },
    cards = {
        back = { 0.08, 0.20, 0.62 },
        backLines = { 0.76, 0.86, 0.98 },
        jokerLetters = { { 0.08, 0.20, 0.62 }, { 0.80, 0.52, 0.04 } },
        joker = "jokeriJoker",
    },
    unitOnBothSides = false,
    rules = {
        { "PELIOHJE" }, { "" },
        { "PUDOTA RAHAA" }, { "K 2 €, J 1 €", needsKeys = true }, { "" },
        { "VALITSE KORTIT" }, { "JA PAINA JAKO." }, { "" },
        { "JOKERI ON AINA" }, { "MUKANA." }, { "TÄYSKÄSI TAI" }, { "PAREMPI 1 €:LLA" }, { "TUO LISÄJOKERIN" }, { "" },
        { "TUPLAUKSESSA" }, { "MUSTA 7 HÄVIÄÄ," }, { "PUNAINEN EI." }, { "" },
    },
}

local KEY_HELP = { "M ÄÄNET", "F KOKO RUUTU", "S JUOVAT", "A ASETUKSET" }
for _, id in ipairs({ "kulta", "jokeri" }) do
    for _, text in ipairs(KEY_HELP) do table.insert(Themes[id].rules, { text, needsKeys = true }) end
end

Themes.RULES_TOP = 6   -- pixels above the first line of the rules

function Themes.ruleHeight(line)
    return line[1] == "" and 6 or 11
end

return Themes

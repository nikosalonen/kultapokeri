-- Hand-drawn pixel art as text grids. '.' is transparent.
-- Pips and suits are masks ('#'), tinted with the suit colour when drawn.
-- Picture cards use the colour letters in FACE_COLOURS.

local M = {}

-- Small pips on the centre panel of a card.
M.pips = {
    h = { ".##.##.", "#######", "#######", "#######", ".#####.", "..###..", "...#..." },
    d = { "...#...", "..###..", ".#####.", "#######", ".#####.", "..###..", "...#..." },
    c = { "..###..", "..###..", "##.#.##", "#######", "##.#.##", "...#...", "..###.." },
    s = { "...#...", "..###..", ".#####.", "#######", "#######", "##.#.##", "..###.." },
}

-- Big suits under the corner rank.
M.suits = {
    h = { ".##...##.", "####.####", "#########", "#########", "#########",
          ".#######.", "..#####..", "...###...", "....#....", "....#...." },
    d = { "....#....", "...###...", "..#####..", ".#######.", "#########",
          "#########", ".#######.", "..#####..", "...###...", "....#...." },
    c = { "...###...", "..#####..", "..#####..", "...###...", ".##.#.##.",
          "#########", "#########", ".##.#.##.", "....#....", "..#####.." },
    s = { "....#....", "...###...", "..#####..", ".#######.", "#########",
          "#########", "###.#.###", ".#..#..#.", "...###...", "..#####.." },
}

M.FACE_COLOURS = {
    k = { 0.08, 0.08, 0.10 },  -- outline
    w = { 1.00, 1.00, 1.00 },
    s = { 1.00, 0.84, 0.68 },  -- skin
    y = { 0.98, 0.82, 0.10 },
    g = { 0.10, 0.58, 0.20 },
    r = { 0.84, 0.08, 0.12 },
    b = { 0.12, 0.26, 0.78 },
    o = { 0.90, 0.50, 0.08 },  -- light hair
    h = { 0.42, 0.22, 0.08 },  -- dark hair
}

-- Turns the left half of a drawing (10 columns and the middle one) into full
-- 21-pixel rows. swap = { r = "g" } recolours the mirrored half.
local function mirrored(rows, swap)
    local full = {}
    for i, row in ipairs(rows) do
        local right = row:sub(1, 10):reverse()
        if swap then right = right:gsub(".", swap) end
        full[i] = row .. right
    end
    return full
end

M.FACE_W, M.FACE_H = 21, 22

-- Upper halves of the picture cards. The lower half is the same, upside down.
M.faces = {
    J = mirrored({
        "....kkkkkkk",
        "...kggggggg",
        "...kgyggygg",
        "...kkkkkkkk",
        "....ooossss",
        "...oosssss" .. "s",
        "...ooskkss" .. "s",
        "...oossksss",
        "...oosssss" .. "k",
        "...ooosssss",
        "....ooossrr",
        "....ooossss",
        "...kkkwwsss",
        ".kkgggkwwww",
        "kgggygggkyy",
        "kggyyygggkr",
        "kgggygggykr",
        "kwwwggggykr",
        "kyyyyyyyyyk",
        "krryrryrrky",
        "kyyyyyyyyyk",
        "kggggggkrrk",
    }, { g = "r", r = "g" }),
    Q = mirrored({
        "......y..y.",
        "......yy.yy",
        "......yyyyy",
        "......yryby",
        "....ooooooo",
        "...oooossss",
        "...oosssss" .. "s",
        "...ooskkss" .. "s",
        "...oossksss",
        "...oosssss" .. "k",
        "...oosssss" .. "s",
        "...oooosrrr",
        "...ooooosss",
        "..kkkkkwsss",
        ".kbbbbbkwww",
        "kbbbybbbkww",
        "kbbyyybbbky",
        "kbbbybbbbkr",
        "kwwwbbbbykr",
        "kyyyyybbyky",
        "krrryybykrr",
        "kbbbbbbykrr",
    }, { b = "r", r = "b" }),
    K = mirrored({
        ".....y....y",
        ".....yy..yy",
        ".....yyyyyy",
        ".....yryyby",
        ".....kkkkkk",
        "....hhsssss",
        "....hssssss",
        "....hskksss",
        "....hssksss",
        "....hsssssk",
        "....hhhsrrr",
        "....hhhhhhh",
        ".....hhhhhh",
        "..kkkkhhhhh",
        ".krrrrkwhhh",
        "krrrbrrkwwh",
        "krrbbbrrkyy",
        "krrrbrrrkby",
        "kwwwrrrrykb",
        "kyyyyyrryky",
        "kbbbyyryykr",
        "krrrrrrryky",
    }, { r = "b", b = "r" }),
}

-- The joker fills the whole panel: a jester in red and green.
M.JOKER_W, M.JOKER_H = 21, 44
M.joker = mirrored({
    "...........",
    ".yy........",
    ".yyrr......",
    "...rrrr....",
    "....rrrrr..",
    "....rrrrrr.",
    ".....rrrrrr",
    ".....rrrrrr",
    "....yyyyyyy",
    "....kkkkkkk",
    ".....ssssss",
    ".....skksss",
    ".....swksss",
    ".....ssssss",
    ".....srsssr",
    ".....ssssss",
    ".....skssss",
    ".....sskkkk",
    "......srrrr",
    "......sssss",
    ".......ssss",
    "..y.y.yssss",
    "..rrgrrgrrg",
    ".yrrgrrgrrg",
    "yrrrggrrgrg",
    ".yrryrgrrgr",
    "...y..rrryr",
    "..kkkrrrrry",
    ".krrrrrrrrk",
    "krrryrrrrry",
    "krryyyrrrrk",
    "krrryrrrrry",
    "krrrrrkrrrk",
    "krrrrkrrrry",
    "krrrrkrryrk",
    "ksskkkryyyy",
    ".sskkrrryrk",
    "....krrrrry",
    "....kyyyyyy",
    "....krrrrrk",
    "...krrrrrrk",
    "...krrryrrk",
    "...krrrrrrk",
    "...kkkkkkkk",
}, { r = "g", g = "r" })

-- "MK" small enough to fit inside the PANOS coin.
M.coinMk = { "#...#.#..#", "##.##.#.#.", "#.#.#.##..", "#...#.#.#.", "#...#.#..#" }

-- Slab-serif letters for the name on the cabinet.
M.TITLE_H = 14
M.title = {
    K = { "######..####", "######..####", ".####..###..", ".####.###...", ".#######....", ".######.....", ".######.....",
          ".#######....", ".####.###...", ".####..###..", ".####..####.", ".####...###.", "######.#####", "######.#####" },
    U = { "#####.#####", "#####.#####", ".###...###.", ".###...###.", ".###...###.", ".###...###.", ".###...###.",
          ".###...###.", ".###...###.", ".###...###.", ".###...###.", ".####.####.", "..#######..", "...#####..." },
    L = { "######.....", "######.....", ".####......", ".####......", ".####......", ".####......", ".####......",
          ".####......", ".####......", ".####....##", ".####....##", ".####...###", "###########", "###########" },
    T = { "###########", "###########", "##..###..##", "##..###..##", "....###....", "....###....", "....###....",
          "....###....", "....###....", "....###....", "....###....", "....###....", "..#######..", "..#######.." },
    A = { "....####....", "....####....", "...######...", "...##.###...", "...##.###...", "..##..####..", "..##...###..",
          "..##...###..", ".#########..", ".#########..", ".##.....###.", ".##.....###.", "####...#####", "####...#####" },
    P = { "#########..", "##########.", ".####..####", ".####...###", ".####...###", ".####...###", ".####..####",
          ".#########.", ".########..", ".####......", ".####......", ".####......", "######.....", "######....." },
    O = { "...#####...", ".#########.", ".####.####.", "####...####", "###.....###", "###.....###", "###.....###",
          "###.....###", "###.....###", "###.....###", "####...####", ".####.####.", ".#########.", "...#####..." },
    E = { "###########", "###########", ".####....##", ".####....##", ".####..#..#", ".####.##...", ".#######...",
          ".#######...", ".####.##...", ".####..#..#", ".####....##", ".####....##", "###########", "###########" },
    R = { "#########...", "##########..", ".####..####.", ".####...###.", ".####...###.", ".####..####.", ".#########..",
          ".########...", ".####.###...", ".####..###..", ".####..###..", ".####..####.", "######..####", "######...###" },
    I = { "######", "######", ".####.", ".####.", ".####.", ".####.", ".####.",
          ".####.", ".####.", ".####.", ".####.", ".####.", "######", "######" },
}

return M

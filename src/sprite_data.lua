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
    a = { 0.68, 0.70, 0.76 },  -- steel, grey hair
    p = { 0.48, 0.18, 0.60 },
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

-- What the four cards of a rank have in common.
local BASE_FACES = {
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

-- Things the figures hold, drawn from the top down.
local SWORD = { ".a..", "kwk.", "kwk.", "kwk.", "kwk.", "kwk.", "kwk.", "kwk.", "kwk.", "kwk.", "yyy.", ".h..", ".y.." }
local AXE = { ".hkk", "khaa", "aaaa", "aaaa", "khaa", ".hkk", ".h..", ".h..", ".h..", ".h..", ".h..", ".h..", ".h.." }
local SPEAR = { ".k..", "kak.", "kak.", "kak.", "rhr.", ".h..", ".h..", ".h..", ".h..", ".h..", ".h..", ".h..", ".h.." }
local SCEPTRE = { ".kk.", "kyyk", "krrk", "kyyk", ".kk.", ".yk.", ".yk.", ".yk.", ".yk.", ".yk.", ".yk.", ".yk." }
local ORB = { ".ky.", "kyyy", ".ky.", "kkkk", "kwbb", "kbbb", "yyyy", "kbbb", "kkkk" }
local LEAF = { "..g.", ".gg.", ".ggg", "gggg", "gggg", ".ggg", ".gg.", "..h.", "..h.", "..h.", ".h.." }
local function flower(petal)
    local two = petal .. petal
    return { "." .. two .. ".", petal .. "yy" .. petal, petal .. "yy" .. petal, "." .. two .. ".",
        ".g..", ".g.g", ".ggg", "gg..", ".g..", ".g.." }
end

-- As in real packs, no two picture cards are alike. For each card:
--   hair, hat, cloth  colours to swap in that part of the drawing
--   item, itemRow     what is held, and the row where it starts
--   profile           the figure looks to the side, so only one eye shows
--   patches           { row, column, pixels } painted on top
local LOOKS = {
    J = {
        s = { hair = "h", hat = { g = "b", y = "r" }, cloth = { g = "b" }, item = SPEAR, itemRow = 1, profile = true },
        h = { hair = "y", hat = { g = "r" }, cloth = {}, item = LEAF, itemRow = 2, profile = true },
        d = { hair = "o", hat = { g = "p" }, cloth = { g = "p", r = "o" }, item = SWORD, itemRow = 1 },
        c = { hair = "k", hat = {}, cloth = { r = "y", y = "r" }, item = flower("w"), itemRow = 4,
            patches = { { 1, 4, "rr" }, { 2, 3, "rr" }, { 3, 3, "r" } } },   -- a feather in the hat
    },
    Q = {
        s = { hair = "h", cloth = { r = "p" }, item = SCEPTRE, itemRow = 2 },
        h = { hair = "y", cloth = { b = "r", r = "b" }, item = flower("r"), itemRow = 5 },
        d = { hair = "o", cloth = { b = "g", r = "o" }, item = flower("p"), itemRow = 5 },
        c = { hair = "k", cloth = { b = "p", r = "g" }, item = flower("b"), itemRow = 5 },
    },
    K = {
        s = { hair = "h", cloth = {}, item = SWORD, itemRow = 1 },
        -- The king of hearts has no moustache, and his sword is behind his head.
        h = { hair = "o", cloth = { b = "g" }, patches = {
            { 6, 1, ".kkk" }, { 7, 1, "kwww" }, { 8, 1, ".kkk" },
            { 5, 18, ".y" }, { 6, 18, "ky" }, { 7, 18, "wyhh" }, { 8, 18, "ky" }, { 9, 18, ".y" }, { 11, 7, "ssrrrrrss" } } },
        d = { hair = "a", cloth = { r = "o" }, item = AXE, itemRow = 2, profile = true },
        c = { hair = "k", cloth = { r = "g", b = "p" }, item = ORB, itemRow = 6 },
    },
}
local HAT_ROWS = { J = 4, Q = 4, K = 5 }      -- the hat or crown ends here
local CLOTH_ROWS = { J = 14, Q = 14, K = 14 }  -- the clothes start here
local HAIR = { J = "o", Q = "o", K = "h" }
local EYE_ROW = { J = 7, Q = 8, K = 8 }
local ITEM_COLUMN = 18

local function paint(row, column, pixels)
    local result = row
    for i = 1, #pixels do
        local c, at = pixels:sub(i, i), column + i - 1
        if c ~= "." and at <= #row then result = result:sub(1, at - 1) .. c .. result:sub(at + 1) end
    end
    return result
end

local function drawFace(rank, look)
    local rows = {}
    for i, row in ipairs(BASE_FACES[rank]) do
        if i <= HAT_ROWS[rank] then
            row = row:gsub(".", look.hat or {})
        else
            row = row:gsub(HAIR[rank], look.hair)
            if i >= CLOTH_ROWS[rank] then
                row = row:gsub(".", look.cloth)
            else
                row = row:gsub("[bg]", "r")   -- mirroring swapped the colour of half the mouth
            end
        end
        rows[i] = row
    end
    if look.profile then
        local eye = EYE_ROW[rank]
        rows[eye] = paint(rows[eye], 13, "sss")
        rows[eye + 1] = paint(rows[eye + 1], 13, "sss")
        rows[eye + 2] = paint(rows[eye + 2], 11, "ssk")   -- the nose moves to the side
    end
    for i, pixels in ipairs(look.item or {}) do
        local at = look.itemRow + i - 1
        rows[at] = paint(rows[at], ITEM_COLUMN, pixels)
    end
    for _, patch in ipairs(look.patches or {}) do
        rows[patch[1]] = paint(rows[patch[1]], patch[2], patch[3])
    end
    return rows
end

-- Upper halves of the picture cards: M.faces[rank][suit]. The lower half is
-- the same, upside down.
M.faces = {}
for rank, looks in pairs(LOOKS) do
    M.faces[rank] = {}
    for suit, look in pairs(looks) do M.faces[rank][suit] = drawFace(rank, look) end
end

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

-- Jokeripokeri's joker: the same jester in blue and yellow with white bells.
-- The face keeps its colours.
local FACE_FROM, FACE_TO = 10, 20
M.jokeriJoker = {}
for i, row in ipairs(M.joker) do
    local swap = (i >= FACE_FROM and i <= FACE_TO) and { g = "r" } or { r = "b", g = "y", y = "w" }
    M.jokeriJoker[i] = row:gsub(".", swap)
end

-- "MK" small enough to fit inside the PANOS coin.
M.coinMk = { "#...#.#..#", "##.##.#.#.", "#.#.#.##..", "#...#.#.#.", "#...#.#..#" }

-- Slab-serif letters for the name on the cabinet.
M.TITLE_H = 14
M.title = {
    J = { "...########", "...########", ".....####..", ".....####..", ".....####..", ".....####..", ".....####..",
          ".....####..", ".....####..", "###..####..", "###..####..", "####.####..", ".########..", "..#####...." },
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

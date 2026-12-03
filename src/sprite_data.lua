-- Hand-drawn pixel art as text grids. '.' is transparent.
-- Pips and corner suits are masks ('#'), tinted with the suit colour when drawn.
-- Face cards use the colour letters in FACE_COLOURS; 'c' and 'd' are the
-- clothing colour and its shade, which follow the suit (red or blue).

local M = {}

M.pips = {
    h = { ".##.##.", "#######", "#######", "#######", ".#####.", "..###..", "...#..." },
    d = { "...#...", "..###..", ".#####.", "#######", ".#####.", "..###..", "...#..." },
    c = { "..###..", "..###..", "##.#.##", "#######", "##.#.##", "...#...", "..###.." },
    s = { "...#...", "..###..", ".#####.", "#######", "#######", "##.#.##", "..###.." },
}

M.cornerSuits = {
    h = { ".#.#.", "#####", "#####", ".###.", "..#.." },
    d = { "..#..", ".###.", "#####", ".###.", "..#.." },
    c = { ".###.", ".###.", "#####", "#.#.#", "..#.." },
    s = { "..#..", ".###.", "#####", "#.#.#", "..#.." },
}

M.star = { "..#..", "#####", ".###.", ".#.#.", "#...#" }

M.FACE_W, M.FACE_H = 22, 28

M.FACE_COLOURS = {
    k = { 0.10, 0.10, 0.10 },  -- outline
    w = { 1.00, 1.00, 1.00 },  -- white
    s = { 1.00, 0.80, 0.60 },  -- skin
    y = { 1.00, 0.85, 0.10 },  -- gold
    r = { 0.85, 0.05, 0.05 },  -- red
    b = { 0.05, 0.15, 0.75 },  -- blue
    h = { 0.45, 0.22, 0.05 },  -- brown hair
    o = { 0.95, 0.60, 0.10 },  -- blonde hair
    g = { 0.62, 0.62, 0.66 },  -- grey beard
    c = { 1, 0, 1 },           -- clothing, replaced per suit
    d = { 1, 0, 1 },           -- clothing shade, replaced per suit
}

local function face(prefix, inner, suffix) return prefix .. inner .. suffix end

M.faces = {}

M.faces.K = {
    "......y...yy...y......",
    "......yy..yy..yy......",
    "......yyyyyyyyyy......",
    "......yryyrryyry......",
    "......yyyyyyyyyy......",
    face(".....h", "ssssssssss", "h....."),
    face(".....h", "skksssskks", "h....."),
    face(".....h", "skssssssks", "h....."),
    face(".....h", "sssskkssss", "h....."),
    face(".....h", "sgggssgggs", "h....."),
    face(".....h", "gggrrrrggg", "h....."),
    face(".....h", "gggggggggg", "h....."),
    "......gggggggggg......",
    ".......gggggggg.......",
    "..ccc...gggggg...ccc..",
    ".ccccccc.gggg.ccccccc.",
    "cccccccc" .. "wwggww" .. "cccccccc",
    "cccccccc" .. "wwyyww" .. "cccccccc",
    "cdcccccc" .. "wyyyyw" .. "ccccccdc",
    "cdcycccc" .. "wwyyww" .. "ccccycdc",
    "cdcyycccc" .. "wwww" .. "ccccyycdc",
    "cdccyyccc" .. "wwww" .. "cccyyccdc",
    "cdcccyycc" .. "wwww" .. "ccyycccdc",
    "cdccccyyc" .. "wwww" .. "cyyccccdc",
    "cdcccccyy" .. "wwww" .. "yycccccdc",
    "cdccccccy" .. "wwww" .. "yccccccdc",
    "cdccccccc" .. "wwww" .. "cccccccdc",
    "cdccccccc" .. "wwww" .. "cccccccdc",
}

M.faces.Q = {
    ".......y..yy..y.......",
    ".......yyyyyyyy.......",
    ".......yryyyyry.......",
    ".....oooooooooooo.....",
    face("....oo", "osssssssso", "oo...."),
    face("....oo", "skksssskks", "oo...."),
    face("....oo", "skssssssks", "oo...."),
    face("....oo", "srsskkssrs", "oo...."),
    face("....oo", "sssrrrrsss", "oo...."),
    face("....oo", "ssssssssss", "oo...."),
    face("....ooo", "ssssssss", "ooo...."),
    face("....oooo", "ssssss", "oooo...."),
    face("...oooo", "wwssssww", "oooo..."),
    face(".ccccccc", "wyyyyw", "ccccccc."),
    face("ccccccc", "wwyrryww", "ccccccc"),
    face("ccdcccc", "cwwwwwwc", "ccccdcc"),
    "ccdcccccc" .. "wwww" .. "ccccccdcc",
    "ccdcccccy" .. "wwww" .. "ycccccdcc",
    "ccdccccyy" .. "wwww" .. "yyccccdcc",
    "ccdcccyyc" .. "wwww" .. "cyycccdcc",
    "ccdccyycc" .. "wwww" .. "ccyyccdcc",
    "ccdcyyccc" .. "wwww" .. "cccyycdcc",
    "ccdyycccc" .. "wwww" .. "ccccyydcc",
    "ccdcccccc" .. "wwww" .. "ccccccdcc",
    "ccdcccccc" .. "wwww" .. "ccccccdcc",
    "ccdcccccc" .. "wwww" .. "ccccccdcc",
    "ccdcccccc" .. "wwww" .. "ccccccdcc",
    "ccdcccccc" .. "wwww" .. "ccccccdcc",
}

M.faces.J = {
    "...............rr.....",
    "..............rr......",
    "......cccccccc" .. "rr" .. "......",
    ".....cccccccccccc.....",
    face("....cc", "yyyyyyyyyy", "cc...."),
    ".....hhhhhhhhhhhh.....",
    face(".....h", "hhsssssshh", "h....."),
    face(".....h", "skksssskks", "h....."),
    face(".....h", "skssssssks", "h....."),
    face(".....h", "sssskkssss", "h....."),
    face(".....h", "sshhsshhss", "h....."),
    face(".....h", "sssrrrrsss", "h....."),
    face("......h", "ssssssss", "h......"),
    "........ssssss........",
    face("..cccccc", "wwwwww", "cccccc.."),
    face(".cccccccc", "wyyw", "cccccccc."),
    face("ccccccccc", "wyyw", "ccccccccc"),
    face("ccdcccccc", "cyyc", "ccccccdcc"),
    face("ccdcccccc", "cccc", "ccccccdcc"),
    face("ccdcccccc", "cyyc", "ccccccdcc"),
    face("ccdcccccc", "cccc", "ccccccdcc"),
    "yyyyyyyyyyyyyyyyyyyyyy",
    face("ccdcccccc", "cyyc", "ccccccdcc"),
    face("ccdcccccc", "cccc", "ccccccdcc"),
    face("ccdcccccc", "cccc", "ccccccdcc"),
    face("ccdcccccc", "cccc", "ccccccdcc"),
    face("ccdcccccc", "cccc", "ccccccdcc"),
    face("ccdcccccc", "cccc", "ccccccdcc"),
}

M.faces.JOKER = {
    "yy..................yy",
    "yyb................ryy",
    ".bb................rr.",
    "..bbb............rrr..",
    "...bbbb........rrrr...",
    "....bbbbb....rrrrr....",
    ".....bbbbbbrrrrrr.....",
    "......yyyyyyyyyy......",
    face(".....k", "ssssssssss", "k....."),
    face(".....k", "skksssskks", "k....."),
    face(".....k", "skssssssks", "k....."),
    face(".....k", "srsskkssrs", "k....."),
    face(".....k", "skssssssks", "k....."),
    face(".....k", "sskrrrrkss", "k....."),
    face("......k", "ssssssss", "k......"),
    "........kssssk........",
    "yryryryryryryryryryryr",
    ".yryryryryryryryryryr.",
    "bbbbbbbbbb" .. "yy" .. "rrrrrrrrrr",
    "bbbbbbbbbb" .. "br" .. "rrrrrrrrrr",
    "bbbbbbbbbb" .. "yy" .. "rrrrrrrrrr",
    "bbbbbbbbbb" .. "br" .. "rrrrrrrrrr",
    "bbbbbbbbbb" .. "yy" .. "rrrrrrrrrr",
    "bbbbbbbbbb" .. "br" .. "rrrrrrrrrr",
    "bbbbbbbbbb" .. "yy" .. "rrrrrrrrrr",
    "bbbbbbbbbb" .. "br" .. "rrrrrrrrrr",
    "bbbbbbbbbb" .. "yy" .. "rrrrrrrrrr",
    "bbbbbbbbbb" .. "br" .. "rrrrrrrrrr",
}

return M

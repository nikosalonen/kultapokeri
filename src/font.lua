-- 5x7 bitmap font (8 rows tall, row 1 holds accent marks) for the poker machine.
local M = {}
M.height = 8

local BLANK5 = "....."

-- Plain glyph: row 1 blank, then the 7 body rows given.
local function plain(...)
  local rows = { BLANK5, ... }
  return rows
end

M.glyphs = {
  ["A"] = plain(".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"),
  ["B"] = plain("####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."),
  ["C"] = plain(".####", "#....", "#....", "#....", "#....", "#....", ".####"),
  ["D"] = plain("####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."),
  ["E"] = plain("#####", "#....", "#....", "####.", "#....", "#....", "#####"),
  ["F"] = plain("#####", "#....", "#....", "####.", "#....", "#....", "#...."),
  ["G"] = plain(".####", "#....", "#....", "#.###", "#...#", "#...#", ".###."),
  ["H"] = plain("#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"),
  ["I"] = plain("#####", "..#..", "..#..", "..#..", "..#..", "..#..", "#####"),
  ["J"] = plain("....#", "....#", "....#", "....#", "#...#", "#...#", ".###."),
  ["K"] = plain("#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"),
  ["L"] = plain("#....", "#....", "#....", "#....", "#....", "#....", "#####"),
  ["M"] = plain("#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"),
  ["N"] = plain("#...#", "##..#", "##..#", "#.#.#", "#..##", "#..##", "#...#"),
  ["O"] = plain(".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."),
  ["P"] = plain("####.", "#...#", "#...#", "####.", "#....", "#....", "#...."),
  ["Q"] = plain(".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"),
  ["R"] = plain("####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"),
  ["S"] = plain(".####", "#....", "#....", ".###.", "....#", "....#", "####."),
  ["T"] = plain("#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."),
  ["U"] = plain("#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."),
  ["V"] = plain("#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."),
  ["W"] = plain("#...#", "#...#", "#...#", "#.#.#", "#.#.#", "##.##", "#...#"),
  ["X"] = plain("#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"),
  ["Y"] = plain("#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."),
  ["Z"] = plain("#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"),

  -- Finnish letters: marks on rows 1 (and 2 for Å), shortened body.
  ["Ä"] = { ".#.#.", ".....", ".###.", "#...#", "#...#", "#####", "#...#", "#...#" },
  ["Ö"] = { ".#.#.", ".....", ".###.", "#...#", "#...#", "#...#", "#...#", ".###." },
  ["Å"] = { "..#..", ".#.#.", ".###.", "#...#", "#...#", "#####", "#...#", "#...#" },

  -- Digits. 0 has a diagonal slash so it never looks like O.
  ["0"] = plain(".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."),
  ["1"] = plain("..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."),
  ["2"] = plain(".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"),
  ["3"] = plain("####.", "....#", "....#", ".###.", "....#", "....#", "####."),
  ["4"] = plain("...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."),
  ["5"] = plain("#####", "#....", "####.", "....#", "....#", "#...#", ".###."),
  ["6"] = plain(".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."),
  ["7"] = plain("#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."),
  ["8"] = plain(".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."),
  ["9"] = plain(".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."),

  -- Punctuation (narrow).
  [" "] = { "...", "...", "...", "...", "...", "...", "...", "..." },
  ["."] = { "..", "..", "..", "..", "..", "..", "##", "##" },
  [","] = { "..", "..", "..", "..", "..", "##", "##", "#." },
  [":"] = { "..", "..", "##", "##", "..", "..", "##", "##" },
  [";"] = { "..", "..", "##", "##", "..", "##", "##", "#." },
  ["-"] = { "....", "....", "....", "....", "####", "....", "....", "...." },
  ["+"] = { ".....", ".....", "..#..", "..#..", "#####", "..#..", "..#..", "....." },
  ["="] = { ".....", ".....", ".....", "#####", ".....", "#####", ".....", "....." },
  ["!"] = { "..", "##", "##", "##", "##", "##", "..", "##" },
  ["?"] = { ".....", ".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.." },
  ["/"] = { ".....", "....#", "....#", "...#.", "..#..", ".#...", "#....", "#...." },
  ["("] = { "...", ".##", "#..", "#..", "#..", "#..", "#..", ".##" },
  [")"] = { "...", "##.", "..#", "..#", "..#", "..#", "..#", "##." },
  ["'"] = { "..", "##", "##", "#.", "..", "..", "..", ".." },
  ['"'] = { "...", "#.#", "#.#", "...", "...", "...", "...", "..." },
  ["%"] = { ".....", "##..#", "##..#", "...#.", "..#..", ".#...", "#..##", "#..##" },
  ["*"] = { ".....", ".....", "#.#.#", ".###.", "#####", ".###.", "#.#.#", "....." },
  ["<"] = { "....", "....", "..#.", ".#..", "#...", ".#..", "..#.", "...." },
  [">"] = { "....", "....", "#...", ".#..", "..#.", ".#..", "#...", "...." },
  ["€"] = plain("..###", ".#...", "####.", ".#...", "####.", ".#...", "..###"),
  ["#"] = { ".....", ".#.#.", "#####", ".#.#.", "#####", ".#.#.", ".....", "....." },
}

-- Fixed glyph order for the font image (pairs() order is not stable).
local ORDER = {}
for c in ("ABCDEFGHIJKLMNOPQRSTUVWXYZ"):gmatch(".") do ORDER[#ORDER + 1] = c end
for _, c in ipairs({ "Ä", "Ö", "Å" }) do ORDER[#ORDER + 1] = c end
for c in ("0123456789"):gmatch(".") do ORDER[#ORDER + 1] = c end
for _, c in ipairs({ " ", ".", ",", ":", ";", "-", "+", "=", "!", "?", "/",
                     "(", ")", "'", '"', "%", "*", "<", ">", "#", "€" }) do
  ORDER[#ORDER + 1] = c
end
M.order = ORDER

-- Lowercase characters mapped to the capital bitmap they reuse.
local LOWER = {}
for c in ("ABCDEFGHIJKLMNOPQRSTUVWXYZ"):gmatch(".") do
  LOWER[#LOWER + 1] = { c:lower(), c }
end
LOWER[#LOWER + 1] = { "ä", "Ä" }
LOWER[#LOWER + 1] = { "ö", "Ö" }
LOWER[#LOWER + 1] = { "å", "Å" }

-- Widening a 5-pixel glyph to 8 pixels: the 1st, 3rd and 5th columns become
-- two pixels wide. This gives the wide letters with thick stems that the
-- original machine's screen has.
local WIDE_COLUMNS = {
  [2] = { 1, 1 },
  [3] = { 2, 1, 2 },
  [4] = { 2, 1, 1, 2 },
  [5] = { 2, 1, 2, 1, 2 },
}
local WIDE_OVERRIDES = { ["0"] = M.glyphs["O"] }   -- no slash through the zero

local function widen(rows)
  local columns = WIDE_COLUMNS[#rows[1]]
  local wide = {}
  for i, row in ipairs(rows) do
    local parts = {}
    for column = 1, #row do
      parts[column] = row:sub(column, column):rep(columns[column])
    end
    wide[i] = table.concat(parts)
  end
  return wide
end
M.widen = widen

-- Width in pixels, with the one-pixel gaps between the letters.
function M.textWidth(text, wide)
  local width = 0
  for c in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do   -- one UTF-8 letter at a time
    local rows = M.glyphs[c]
    width = width + #(wide and widen(rows) or rows)[1] + 1
  end
  return math.max(0, width - 1)
end

-- The style for a text that has `room` pixels: "wide" if that fits, else "normal".
function M.pick(text, room)
  return M.textWidth(text, true) <= room and "wide" or "normal"
end

-- options.wide: the wide style.
function M.build(options)
  options = options or {}
  local function bitmap(c)
    if not options.wide then return M.glyphs[c] end
    return widen(WIDE_OVERRIDES[c] or M.glyphs[c])
  end

  -- Ordered list of {character, bitmap}.
  local list = {}
  for _, c in ipairs(ORDER) do list[#list + 1] = { c, bitmap(c) } end
  for _, pair in ipairs(LOWER) do list[#list + 1] = { pair[1], bitmap(pair[2]) } end

  local width = 1
  for _, item in ipairs(list) do width = width + #item[2][1] + 1 end

  local data = love.image.newImageData(width, M.height)
  data:mapPixel(function() return 0, 0, 0, 0 end)
  for y = 0, M.height - 1 do data:setPixel(0, y, 1, 0, 1, 1) end

  local x = 1
  local chars = {}
  for _, item in ipairs(list) do
    local rows = item[2]
    local w = #rows[1]
    for row = 1, M.height do
      local line = rows[row]
      for col = 1, w do
        if line:sub(col, col) == "#" then data:setPixel(x + col - 1, row - 1, 1, 1, 1, 1) end
      end
    end
    for y = 0, M.height - 1 do data:setPixel(x + w, y, 1, 0, 1, 1) end
    x = x + w + 1
    chars[#chars + 1] = item[1]
  end

  local font = love.graphics.newImageFont(data, table.concat(chars), 1)
  font:setFilter("nearest", "nearest")
  return font
end

return M

package.path = "./?.lua;" .. package.path
local font = require("src.font")

local failures = 0
local function fail(msg) print("FAIL: " .. msg); failures = failures + 1 end

local required = {}
for c in ("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,:;-+=!?/()'\"%*<>#"):gmatch(".") do
  required[#required + 1] = c
end
for _, c in ipairs({ "Ä", "Ö", "Å", "€" }) do required[#required + 1] = c end

for _, c in ipairs(required) do
  if not font.glyphs[c] then fail("missing glyph '" .. c .. "'") end
end

local count = 0
for c, rows in pairs(font.glyphs) do
  count = count + 1
  if #rows ~= 8 then
    fail("'" .. c .. "' has " .. #rows .. " rows")
  else
    local w = #rows[1]
    if w < 1 or w > 5 then fail("'" .. c .. "' width " .. w .. " out of 1-5") end
    for i, row in ipairs(rows) do
      if #row ~= w then fail("'" .. c .. "' row " .. i .. " length " .. #row .. " != " .. w) end
      if row:find("[^#.]") then fail("'" .. c .. "' row " .. i .. " has invalid characters") end
    end
  end
end

for c in ("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"):gmatch(".") do
  local rows = font.glyphs[c]
  if rows and rows[1]:find("#") then fail("'" .. c .. "' row 1 is not blank") end
end

for c, rows in pairs(font.glyphs) do
  local wide = font.widen(rows)
  for i, row in ipairs(wide) do
    if #row ~= #wide[1] then fail("wide '" .. c .. "' row " .. i .. " has a different length") end
  end
end

if failures > 0 then os.exit(1) end
print("font OK: " .. count .. " glyphs")
os.exit(0)

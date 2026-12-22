-- Where everything goes on the cabinet, in virtual canvas pixels.
-- Pure Lua so it can be tested without LÖVE.
--
-- "landscape" is a wide machine for computers and phones held sideways, with
-- the pay table and the rules printed on both sides of the screen. "portrait"
-- is for phones held upright: the same screen, bigger buttons, and the lower
-- red part of the cabinet fills the space that is left. Both also come without
-- the cabinet ("bare"): just the screen and the buttons, drawn larger.

local Picture = require("src.picture")

local Layout = {}

Layout.LANDSCAPE_W, Layout.LANDSCAPE_H = 560, 360
Layout.PORTRAIT_W = 328
Layout.PORTRAIT_MIN_H = 420
Layout.PORTRAIT_MAX_H = 720
Layout.BARE_LANDSCAPE_W, Layout.BARE_LANDSCAPE_H = 458, 302

-- Lower row of the button panel, left to right.
Layout.LOWER_ROW = { "tuplaus", "pieni", "suuri", "panos", "voitonmaksu", "jako" }

local GLASS_MARGIN = 4   -- black glass around the picture, top and bottom

-- Two rows of buttons: VALITSE 1-5 on top, the other six below. The original
-- has no button in the sixth column of the top row; ours opens the settings.
local function placeButtons(L, x, pitch, w, upperY, upperH, lowerY, lowerH)
    for column = 1, 6 do
        local left = x + (column - 1) * pitch
        if column <= 5 then
            L.buttons[column] = { x = left, y = upperY, w = w, h = upperH }
        end
        L.buttons[Layout.LOWER_ROW[column]] = { x = left, y = lowerY, w = w, h = lowerH }
    end
    L.buttons.settings = { x = x + 5 * pitch, y = upperY, w = w, h = upperH }
end

local function landscape()
    local L = {
        kind = "landscape", w = Layout.LANDSCAPE_W, h = Layout.LANDSCAPE_H,
        header = { x = 6, y = 4, w = 196, h = 34 },
        banner = { x = 208, y = 4, w = 212, h = 34 },
        glass = { x = 112, y = 43, w = 336, h = Picture.H + 2 * GLASS_MARGIN },
        payPanel = { x = 9, y = 47, w = 99, h = 112 },
        emblem = { x = 9, y = 165, w = 99, h = 110 },
        rulesPanel = { x = 452, y = 47, w = 99, h = 228 },
        panelY = 285,
        buttons = {
            coinSmall = { x = 426, y = 6, w = 60, h = 30 },
            coinBig = { x = 492, y = 6, w = 60, h = 30 },
        },
    }
    L.picture = { x = L.glass.x + (L.glass.w - Picture.W) / 2, y = L.glass.y + GLASS_MARGIN }
    placeButtons(L, 30, 86, 70, 289, 25, 320, 26)
    L.hintY = 350
    return L
end

-- height is between PORTRAIT_MIN_H and PORTRAIT_MAX_H. Height above the
-- minimum goes first to bigger buttons and gaps, then to the lower cabinet.
local function portrait(height)
    local extra = height - Layout.PORTRAIT_MIN_H
    local function share(fraction, most) return math.floor(math.min(extra * fraction, most)) end
    local bannerH = 34 + share(0.08, 10)
    local rowH = 44 + share(0.16, 22)
    local gap = 7 + share(0.05, 9)

    local L = {
        kind = "portrait", w = Layout.PORTRAIT_W, h = height,
        header = { x = 4, y = 3, w = 320, h = 22 },
        buttons = {},
    }
    local y = 28
    L.banner = { x = 4, y = y, w = 194, h = bannerH }
    L.buttons.coinSmall = { x = 204, y = y, w = 57, h = bannerH }
    L.buttons.coinBig = { x = 267, y = y, w = 57, h = bannerH }
    y = y + bannerH + 4
    L.glass = { x = 0, y = y, w = Layout.PORTRAIT_W, h = Picture.H + 2 * GLASS_MARGIN }
    L.picture = { x = 4, y = y + GLASS_MARGIN }
    y = y + L.glass.h + 3
    L.panelY = y
    placeButtons(L, 4, 54, 50, y + gap, rowH, y + 2 * gap + rowH, rowH)
    y = y + 3 * gap + 2 * rowH
    L.lower = { x = 0, y = y, w = Layout.PORTRAIT_W, h = height - y }
    return L
end

-- Without the cabinet the coin buttons get a seventh column.
local function bareLandscape()
    local L = {
        kind = "landscape", bare = true, w = Layout.BARE_LANDSCAPE_W, h = Layout.BARE_LANDSCAPE_H,
        buttons = {},
    }
    L.glass = { x = (L.w - Layout.PORTRAIT_W) / 2, y = 0, w = Layout.PORTRAIT_W, h = Picture.H + 2 * GLASS_MARGIN }
    L.picture = { x = L.glass.x + GLASS_MARGIN, y = GLASS_MARGIN }
    placeButtons(L, 4, 65, 60, 241, 26, 272, 26)
    L.buttons.coinSmall = { x = 394, y = 241, w = 60, h = 26 }
    L.buttons.coinBig = { x = 394, y = 272, w = 60, h = 26 }
    return L
end

-- Without the cabinet the coin buttons get a row of their own at the bottom.
local function barePortrait(height)
    local extra = height - Layout.PORTRAIT_MIN_H
    local rowH = 56 + math.floor(math.min(extra * 0.25, 34))
    local coinH = 40 + math.floor(math.min(extra * 0.10, 14))
    local gap = 7 + math.floor(math.min(extra * 0.05, 9))
    local L = { kind = "portrait", bare = true, w = Layout.PORTRAIT_W, buttons = {} }
    L.glass = { x = 0, y = 0, w = L.w, h = Picture.H + 2 * GLASS_MARGIN }
    L.picture = { x = GLASS_MARGIN, y = GLASS_MARGIN }

    local upperY = L.glass.h + gap
    local lowerY = upperY + rowH + gap
    local coinY = lowerY + rowH + gap
    placeButtons(L, 4, 54, 50, upperY, rowH, lowerY, rowH)
    L.buttons.coinSmall = { x = 4, y = coinY, w = 158, h = coinH }
    L.buttons.coinBig = { x = 166, y = coinY, w = 158, h = coinH }
    L.h = coinY + coinH + 4
    return L
end

-- Picks the layout for a window of viewW x viewH (any units). bare leaves out
-- the cabinet.
function Layout.fit(viewW, viewH, bare)
    if viewW >= viewH * 0.85 then
        return bare and bareLandscape() or landscape()
    end
    local height = math.floor(Layout.PORTRAIT_W * viewH / viewW)
    height = math.max(Layout.PORTRAIT_MIN_H, math.min(Layout.PORTRAIT_MAX_H, height))
    return bare and barePortrait(height) or portrait(height)
end

return Layout

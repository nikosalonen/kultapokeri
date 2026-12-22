local T = require("tests.lib")
local Settings = require("src.settings")
local test, eq = T.test, T.eq

test("settings: defaults", function()
    local settings = Settings.new(nil)
    eq(settings.machine, "jokeri"); eq(settings.cabinet, true)
    eq(settings.sound, true); eq(settings.scanlines, true); eq(settings.isOpen, false)
end)

test("settings: an old file that only knows the cabinet", function()
    local old = Settings.new("cabinet off")
    eq(old.cabinet, false); eq(old.machine, "jokeri"); eq(old.sound, true)
    eq(Settings.new("cabinet on").cabinet, true)
end)

test("settings: a damaged file falls back to the defaults", function()
    local settings = Settings.new("machine bingo\ncabinet maybe\nsound\nrubbish off")
    eq(settings.machine, "jokeri"); eq(settings.cabinet, true); eq(settings.sound, true)
    eq(settings.rubbish, nil)
end)

test("settings: every change is remembered", function()
    for _, row in ipairs(Settings.ROWS) do
        local settings = Settings.new(nil)
        settings:toggle(row.key)
        local again = Settings.new(settings:encode())
        for _, other in ipairs(Settings.ROWS) do eq(again[other.key], settings[other.key], row.key .. ", " .. other.key) end
        T.truthy(again[row.key] ~= Settings.new(nil)[row.key], row.key .. " changed")
    end
end)

test("settings: the machine switches there and back", function()
    local settings, changes = Settings.new(nil), {}
    settings.onChange = function(key) table.insert(changes, key .. " " .. settings.machine) end
    settings:toggle("machine"); settings:toggle("machine")
    eq(table.concat(changes, ", "), "machine kulta, machine jokeri")
end)

test("settings: the panel's texts", function()
    local settings = Settings.new(nil)
    local function row(index) return Settings.ROWS[index].label .. " " .. settings:valueText(Settings.ROWS[index].key) end
    eq(row(1), "PELI JOKERIPOKERI"); eq(row(2), "KAAPPI NÄKYVISSÄ")
    eq(row(3), "ÄÄNET PÄÄLLÄ"); eq(row(4), "JUOVAT PÄÄLLÄ")
    for _, each in ipairs(Settings.ROWS) do settings:toggle(each.key) end
    eq(row(1), "PELI KULTAPOKERI"); eq(row(2), "KAAPPI PIILOSSA")
    eq(row(3), "ÄÄNET POIS"); eq(row(4), "JUOVAT POIS")
end)

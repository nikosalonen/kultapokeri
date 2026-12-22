-- The player's choices: which machine to play, and how it looks and sounds.
-- Pure Lua. The panel that changes them is drawn by src/screen.lua.

local Machines = require("src.machines")

local Settings = { FILE = "settings.txt" }
Settings.__index = Settings

-- The rows of the settings panel, top to bottom.
Settings.ROWS = {
    { key = "machine", label = "PELI" },
    { key = "cabinet", label = "KAAPPI", on = "NÄKYVISSÄ", off = "PIILOSSA" },
    { key = "sound", label = "ÄÄNET", on = "PÄÄLLÄ", off = "POIS" },
    { key = "scanlines", label = "JUOVAT", on = "PÄÄLLÄ", off = "POIS" },
}

local OTHER_MACHINE = { jokeri = "kulta", kulta = "jokeri" }

-- text is the settings file, one "key value" pair a line. Anything missing or
-- damaged gets its default.
function Settings.new(text)
    local self = setmetatable({
        machine = Machines.DEFAULT, cabinet = true, sound = true, scanlines = true,
        isOpen = false,   -- the panel is on the screen
        onChange = nil,   -- called with the key of the setting that changed
    }, Settings)
    local saved = {}
    for key, value in (text or ""):gmatch("(%a+) (%a+)") do saved[key] = value end
    if OTHER_MACHINE[saved.machine] then self.machine = saved.machine end
    for _, key in ipairs({ "cabinet", "sound", "scanlines" }) do
        if saved[key] == "on" or saved[key] == "off" then self[key] = saved[key] == "on" end
    end
    return self
end

function Settings:encode()
    local lines = {}
    for _, row in ipairs(Settings.ROWS) do
        local value = self[row.key]
        if row.key ~= "machine" then value = value and "on" or "off" end
        table.insert(lines, row.key .. " " .. value)
    end
    return table.concat(lines, "\n") .. "\n"
end

function Settings:toggle(key)
    if key == "machine" then
        self.machine = OTHER_MACHINE[self.machine]
    else
        self[key] = not self[key]
    end
    if self.onChange then self.onChange(key) end
end

function Settings:valueText(key)
    if key == "machine" then return Machines[self.machine].title end
    for _, row in ipairs(Settings.ROWS) do
        if row.key == key then return self[key] and row.on or row.off end
    end
end

return Settings

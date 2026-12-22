-- A small stand-in for LÖVE, so that src/sound.lua and src/app.lua can run in
-- the tests. It draws nothing. Sounds "play" on a clock that the test moves.

local FakeLove = {}

local function object(fields)
    return setmetatable(fields or {}, { __index = function() return function() end end })
end

local function sized(width, height)
    return object({ getWidth = function() return width end, getHeight = function() return height end })
end

-- files: the save folder, as a table of texts.
function FakeLove.new(files)
    local fake = { now = 0, files = files or {}, quits = 0 }
    local work = 0

    local function newSource(data)
        local source = { startedAt = nil }
        function source:play() self.startedAt = fake.now end
        function source:stop() self.startedAt = nil end
        function source:setLooping(looping) self.looping = looping end
        function source:isPlaying()
            return self.startedAt ~= nil and (self.looping or fake.now < self.startedAt + data.seconds)
        end
        return source
    end

    fake.love = {
        graphics = setmetatable({
            getDimensions = function() return 1120, 720 end,
            newCanvas = sized,
            newImage = function(data) return sized(data:getWidth(), data:getHeight()) end,
            newImageFont = function() return object({ getWidth = function(_, text) return 6 * #text end }) end,
        }, { __index = function() return function() end end }),
        image = { newImageData = sized },
        sound = { newSoundData = function(count, rate) return object({ seconds = count / rate }) end },
        audio = { newSource = newSource },
        timer = { getTime = function() work = work + 1; return work end },
        math = { random = math.random },
        system = { getOS = function() return "OS X" end },
        event = { quit = function() fake.quits = fake.quits + 1 end },
        window = { getDPIScale = function() return 2 end },
        filesystem = {
            getInfo = function(name) return fake.files[name] and {} or nil end,
            read = function(name) return fake.files[name] end,
            write = function(name, text) fake.files[name] = text end,
        },
    }
    return fake
end

-- Runs fn with this LÖVE in place, and takes it away again even on an error.
function FakeLove.with(fake, fn)
    local before = rawget(_G, "love")
    rawset(_G, "love", fake.love)
    local ok, message = pcall(fn)
    rawset(_G, "love", before)
    if not ok then error(message, 0) end
end

return FakeLove

-- Keeps the last seconds of play for a bug report (love/app/bug_report.lua), in memory only: a small picture twelve times a second, read back
-- without waiting for it and packed by a thread of the engine's (love.video.newRecorder), and the sound, which the sound's own thread hands in.
-- Only a frame that is due goes by way of a canvas; all others are drawn as ever.
local DmgSynth = require("love.game.dmg_synth")

local PlayRecorder = {}
PlayRecorder.__index = PlayRecorder

local KEEPS = { seconds = 12, rate = 12, quality = 50, maxbytes = 5 * 1024 * 1024, samplerate = DmgSynth.SAMPLE_RATE, channels = 1 }
-- A leafy scene takes 25 KiB a picture and three and a half megabytes in all.
-- The rows of its pictures, and the longest a frame counts for, as after a pause.
local ROWS, LONGEST = 288, 0.25

-- `wanted()` answers whether it is to record. An engine without a recorder, or a hidden run, has none.
function PlayRecorder.new(wanted, always)
    local able = love and love.video and love.video.newRecorder and (always or not love._hidden)
    return setmetatable({ recorder = able and love.video.newRecorder(KEEPS) or nil, wanted = wanted, clock = 0, pictures = 0 }, PlayRecorder)
end

local function into(canvas, draw)
    love.graphics.push("all")
    love.graphics.reset()
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 1)
    draw()
    love.graphics.pop()
end

function PlayRecorder:_canvases(width, height)
    if self.full and self.full:getWidth() == width and self.full:getHeight() == height then return end
    self:_drop()
    local rows = math.min(ROWS, height)
    self.full = love.graphics.newCanvas(width, height)
    self.half = love.graphics.newCanvas(math.ceil(width / 2), math.ceil(height / 2))
    self.small = love.graphics.newCanvas(math.max(2, math.floor(width * rows / height / 2 + 0.5) * 2), rows)
end

function PlayRecorder:_drop()
    for _, name in ipairs({ "full", "half", "small" }) do
        if self[name] then self[name]:release() end
        self[name] = nil
    end
    self.reading = nil
end

local function fill(from, to)
    into(to, function() love.graphics.draw(from, 0, 0, 0, to:getWidth() / from:getWidth(), to:getHeight() / from:getHeight()) end)
end

-- Hands in the picture asked for some frames ago, once it is there.
function PlayRecorder:_collect()
    local reading = self.reading
    if not reading then return end
    reading.back:update()
    if not reading.back:isComplete() then return end
    self.reading = nil
    if not reading.back:hasError() then
        self.recorder:addImage(reading.back:getImageData(), reading.at)
        self.pictures = self.pictures + 1
    end
end

-- How many pictures it has taken since the start.
function PlayRecorder:kept() return self.pictures end

-- Draws a frame of the game with `draw`, and keeps it when one is due.
function PlayRecorder:draw(draw)
    if not self.recorder or not self.wanted() then return draw() end
    self.clock = self.clock + math.min(LONGEST, love.timer.getDelta())
    self:_collect()
    if self.reading or not self.recorder:isDue(self.clock) then return draw() end
    self:_canvases(love.graphics.getDimensions())
    into({ self.full, depth = true }, draw)
    love.graphics.push("all")
    love.graphics.reset()
    love.graphics.setBlendMode("replace")
    love.graphics.draw(self.full)
    love.graphics.pop()
    fill(self.full, self.half)
    fill(self.half, self.small)
    self.reading = { back = love.graphics.readbackTextureAsync(self.small), at = self.clock }
end

-- One frame as a picture of its full size, for which it waits.
function PlayRecorder.picture(draw)
    local canvas = love.graphics.newCanvas(love.graphics.getDimensions())
    into({ canvas, depth = true }, draw)
    local picture = love.graphics.readbackTexture(canvas)
    canvas:release()
    return picture
end

-- What is kept now, for playing back and saving: the engine's recorder, or nil when there is nothing.
function PlayRecorder:hold()
    if not self.recorder or not self.wanted() then return nil end
    if self.reading then
        self.reading.back:wait()
        self:_collect()
    end
    return self.recorder:hold() and self.recorder or nil
end

return PlayRecorder

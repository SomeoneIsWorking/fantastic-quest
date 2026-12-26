-- The hand FFA's menus point with, 16 by 16 pixels, in the interface's four colours.
local HudTiles = require("love.assets.hud_tiles")

local Hand = {}
Hand.__index = Hand

local SIZE = HudTiles.HAND_SIZE
-- OBP0 $D0 as FFA sets it (00:2061): the pixel's shade by its colour number, whose 0 is clear.
local SHADES = { 0, 1, 3 }

function Hand.new(pixels)
    return setmetatable({ pixels = pixels, image = nil, colors = nil }, Hand)
end

function Hand:_ensure_image(colors)
    if self.image and self.colors == colors then return end
    self:release()
    local data = love.image.newImageData(SIZE, SIZE)
    for index, pixel in ipairs(self.pixels) do
        local color = colors[(SHADES[pixel] or 0) + 1]
        data:setPixel((index - 1) % SIZE, math.floor((index - 1) / SIZE), color[1], color[2], color[3], pixel == 0 and 0 or 1)
    end
    self.image, self.colors = love.graphics.newImage(data), colors
    self.image:setFilter("nearest", "nearest")
end

function Hand:draw(colors, x, y, scale)
    self:_ensure_image(colors)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(self.image, x, y, 0, scale, scale)
end

function Hand:release()
    if self.image then self.image:release() end
    self.image, self.colors = nil, nil
end

return Hand

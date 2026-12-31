-- A button of a menu on the glass: a plate of FFA's paper with its word, or the sign of the button of play it stands for. It goes down
-- under a finger.
local TouchPlate = {}

local LETTER = 8

local function fill(font, shade, x, y, width, height, round)
    local color = font.atlas.colors[shade]
    love.graphics.setColor(color[1], color[2], color[3], 1)
    love.graphics.rectangle("fill", x, y, width, height, round)
end

-- `glyph(name, x, y, size)` draws a sign.
function TouchPlate.draw(font, label, x, y, width, height, scale, held, sign, glyph)
    x, y, width, height = math.floor(x), math.floor(y), math.floor(width), math.floor(height)
    local down, foot = held and scale or 0, (held and 1 or 3) * scale
    fill(font, 4, x, y + down, width, height - down, 3 * scale)
    fill(font, held and 2 or 1, x + scale, y + down + scale, width - 2 * scale, height - down - scale - foot, 2 * scale)
    local middle = y + down + scale + (height - down - scale - foot) / 2
    if sign then
        local color = font.atlas.colors[4]
        love.graphics.setColor(color[1], color[2], color[3], 1)
        glyph(sign, x + width / 2, middle, height * 0.3)
        love.graphics.setColor(1, 1, 1, 1)
    else
        love.graphics.setColor(1, 1, 1, 1)
        assert(font:draw_text(label, math.floor(x + (width - #label * LETTER * scale) / 2 + scale / 2), math.floor(middle - LETTER * scale / 2 + scale / 2), scale))
    end
end

return TouchPlate

-- A button of a menu on the glass: a plate of FFA's paper with its word, or the sign of the button of play it stands for. It goes down
-- under a finger. A button of play shows what it holds.
local Window = require("love.render.ffa_window")

local TouchPlate = {}

local LETTER = 8

local function fill(font, shade, x, y, width, height, round)
    local color = font.atlas.colors[shade]
    love.graphics.setColor(color[1], color[2], color[3], 1)
    love.graphics.rectangle("fill", x, y, width, height, round)
end

local function write(font, text, letters, x, middle, scale)
    love.graphics.setColor(1, 1, 1, 1)
    assert(font:draw_text(text, math.floor(x - letters * LETTER * scale / 2), math.floor(middle - LETTER * scale / 2), scale))
end

-- `glyph(name, x, y, size)` draws a sign. `holds` { name, icon, tells } is what the button of play has on it (love/game/bound_buttons.lua): its picture
-- beside the button's own name or sign, and its name where the picture does not tell.
function TouchPlate.draw(font, label, x, y, width, height, scale, held, sign, glyph, holds)
    x, y, width, height = math.floor(x), math.floor(y), math.floor(width), math.floor(height)
    local down, foot = held and scale or 0, (held and 1 or 3) * scale
    fill(font, 4, x, y + down, width, height - down, 3 * scale)
    fill(font, held and 2 or 1, x + scale, y + down + scale, width - 2 * scale, height - down - scale - foot, 2 * scale)
    local middle = y + down + scale + (height - down - scale - foot) / 2
    local thing = holds and holds.name and holds
    local first, name = x + width * (thing and thing.icon and 0.24 or 0.5), thing and not thing.tells and Window.writable(thing.name)
    local row = name and middle - height * 0.17 or middle
    if name then write(font, name, #name, x + width / 2, middle + height * 0.24, scale * math.min(0.75, (width / scale - 6) / (#name * LETTER))) end
    if thing and thing.icon then write(font, "[" .. thing.icon .. "]", 1, x + width * (name and 0.7 or 0.66), row, name and scale * 1.5 or scale * 2) end
    if sign then
        local color = font.atlas.colors[4]
        love.graphics.setColor(color[1], color[2], color[3], 1)
        glyph(sign, first, row, height * (thing and 0.2 or 0.3))
        love.graphics.setColor(1, 1, 1, 1)
    else
        love.graphics.setColor(1, 1, 1, 1)
        assert(font:draw_text(label, math.floor(first - #label * LETTER * scale / 2 + scale / 2), math.floor(row - LETTER * scale / 2 + scale / 2), scale))
    end
end

return TouchPlate

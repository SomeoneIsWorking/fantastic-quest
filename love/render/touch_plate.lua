-- A button of a menu on the glass: a plate of FFA's paper with its word, or the sign of the button of play it stands for. It goes down
-- under a finger. A button of play shows what it holds.
local ThingArt = require("love.render.thing_art")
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

-- What a button of play has on it, one way for all of them: its number or sign at the left, the thing's picture at the right, the name below.
-- The name's letters have one size, in which the longest names (seven letters) fit.
local LEFT, RIGHT, LONGEST = 0.27, 0.69, 7

local function sign_at(font, glyph, sign, x, y, size)
    local color = font.atlas.colors[4]
    love.graphics.setColor(color[1], color[2], color[3], 1)
    glyph(sign, x, y, size)
    love.graphics.setColor(1, 1, 1, 1)
end

local function draw_holding(font, label, x, middle, width, height, scale, sign, glyph, thing)
    local row, name = middle - height * 0.15, thing.name and Window.writable(thing.name)
    if sign then sign_at(font, glyph, sign, x + width * LEFT, row, height * 0.2) else write(font, label, #label, x + width * LEFT + scale / 2, row, scale) end
    if not name then return end
    if ThingArt.has(thing) then
        local wide = math.floor(scale * 1.5)
        ThingArt.draw(font, thing, math.floor(x + width * RIGHT - ThingArt.SIZE * wide / 2), math.floor(row - ThingArt.SIZE * wide / 2), wide)
    end
    write(font, name, #name, x + width / 2 + scale / 2, middle + height * 0.26, math.max(1, math.floor((width - 4 * scale) / (LONGEST * LETTER))))
end

-- `glyph(name, x, y, size)` draws a sign. `holds` is what the button of play has on it (love/game/bound_buttons.lua).
function TouchPlate.draw(font, label, x, y, width, height, scale, held, sign, glyph, holds)
    x, y, width, height = math.floor(x), math.floor(y), math.floor(width), math.floor(height)
    local down, foot = held and scale or 0, (held and 1 or 3) * scale
    fill(font, 4, x, y + down, width, height - down, 3 * scale)
    fill(font, held and 2 or 1, x + scale, y + down + scale, width - 2 * scale, height - down - scale - foot, 2 * scale)
    local middle = y + down + scale + (height - down - scale - foot) / 2
    if holds then draw_holding(font, label, x, middle, width, height, scale, sign, glyph, holds)
    elseif sign then sign_at(font, glyph, sign, x + width / 2, middle, height * 0.3)
    else write(font, label, #label, x + width / 2 + scale / 2, middle + scale / 2, scale) end
end

return TouchPlate

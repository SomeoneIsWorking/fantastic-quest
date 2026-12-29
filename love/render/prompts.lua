-- Writes a text in FFA's letters that may name a PlayStation controller's shapes (love/button_names.lua): each is drawn in the room of one letter.
local ButtonNames = require("love.button_names")

local Prompts = {}

-- In pixels of FFA's, from the letter's left top; a letter fills seven of its eight.
local function shape(sign, x, y, scale)
    local signs, middle = ButtonNames.SIGNS, 3.5 * scale
    love.graphics.setLineWidth(scale)
    if sign == signs.cross then
        love.graphics.line(x + scale, y + scale, x + 6 * scale, y + 6 * scale)
        love.graphics.line(x + 6 * scale, y + scale, x + scale, y + 6 * scale)
    elseif sign == signs.circle then love.graphics.circle("line", x + middle, y + middle, 2.9 * scale)
    elseif sign == signs.square then love.graphics.rectangle("line", x + scale, y + scale, 5 * scale, 5 * scale)
    else love.graphics.polygon("line", x + middle, y + 0.8 * scale, x + 6.4 * scale, y + 5.8 * scale, x + 0.6 * scale, y + 5.8 * scale) end
    love.graphics.setLineWidth(1)
end

-- As the font's own draw_text; the shapes have the colour of its letters.
function Prompts.text(font, text, x, y, scale)
    local drawn, problem = font:draw_text(text:gsub(ButtonNames.IS_SIGN, " "), x, y, scale)
    if not drawn or not text:find(ButtonNames.IS_SIGN) then return drawn, problem end
    local red, green, blue, alpha = love.graphics.getColor()
    local ink = font.atlas.colors[4]
    love.graphics.setColor(ink[1] * red, ink[2] * green, ink[3] * blue, alpha)
    for place, sign in text:gmatch("()(" .. ButtonNames.IS_SIGN .. ")") do shape(sign, x + (place - 1) * 8 * scale, y, scale) end
    love.graphics.setColor(red, green, blue, alpha)
    return true
end

return Prompts
